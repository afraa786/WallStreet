import 'package:alpharedge_flutter/data/local/local_repository.dart';
import 'package:alpharedge_flutter/data/local/signals.dart';
import 'package:alpharedge_flutter/data/local/tax_engine.dart';
import 'package:alpharedge_flutter/data/local/yahoo_client.dart';
import 'package:alpharedge_flutter/data/models/tax_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Trade _t(String symbol, String type, int qty, double price, String date) {
  final d = DateTime.parse('${date}T11:00:00');
  return Trade(
    id: '$symbol$type$date',
    symbol: symbol,
    type: type,
    quantity: qty.toDouble(),
    pricePerUnit: price,
    totalAmount: qty * price,
    timestamp: d,
    financialYear: EquityTaxRules.financialYearOf(d),
  );
}

Trade buy(String s, int q, double p, String d) => _t(s, 'BUY', q, p, d);
Trade sell(String s, int q, double p, String d) => _t(s, 'SELL', q, p, d);

void main() {
  final engine = TaxEngine();

  group('tax engine (same cases as the backend)', () {
    test('short-term gain is taxed at 20% plus cess', () {
      final s = engine.calculate('2025-26', [buy('INFY', 10, 100, '2025-05-01'), sell('INFY', 10, 150, '2025-09-01')]);
      expect(s.shortTermGain, 500);
      expect(s.shortTermTax, 100);
      expect(s.cess, 4);
      expect(s.totalTax, 104);
      expect(s.matchedLots.first.longTerm, isFalse);
    });

    test('long-term gain under the exemption is tax free', () {
      final s = engine.calculate('2025-26', [buy('TCS', 100, 3000, '2024-01-10'), sell('TCS', 100, 4000, '2025-06-01')]);
      expect(s.longTermGain, 100000);
      expect(s.ltcgExemptionUsed, 100000);
      expect(s.totalTax, 0);
    });

    test('long-term gain above the exemption is taxed at 12.5%', () {
      final s = engine.calculate('2025-26', [buy('TCS', 100, 2000, '2024-01-10'), sell('TCS', 100, 4000, '2025-06-01')]);
      expect(s.longTermGain, 200000);
      expect(s.taxableLongTermGain, 75000);
      expect(s.longTermTax, 9375);
      expect(s.totalTax, 9750);
    });

    test('short-term loss is set off against long-term gain', () {
      final s = engine.calculate('2025-26', [
        buy('TCS', 100, 2000, '2024-01-10'),
        sell('TCS', 100, 4000, '2025-06-01'),
        buy('WIPRO', 100, 500, '2025-05-01'),
        sell('WIPRO', 100, 200, '2025-08-01'),
      ]);
      expect(s.shortTermLoss, 30000);
      expect(s.netLongTermGain, 170000);
      expect(s.taxableLongTermGain, 45000);
      expect(s.totalTax, 5850);
      expect(s.shortTermLossCarriedForward, 0);
    });

    test('long-term loss cannot reduce short-term gain', () {
      final s = engine.calculate('2025-26', [
        buy('ITC', 100, 400, '2024-01-10'),
        sell('ITC', 100, 350, '2025-06-01'),
        buy('SBIN', 100, 700, '2025-05-01'),
        sell('SBIN', 100, 800, '2025-08-01'),
      ]);
      expect(s.netShortTermGain, 10000);
      expect(s.totalTax, 2080);
      expect(s.longTermLossCarriedForward, 5000);
    });

    test('exactly twelve months is still short-term', () {
      expect(EquityTaxRules.isLongTerm(DateTime(2024, 6, 1), DateTime(2025, 6, 1)), isFalse);
      expect(EquityTaxRules.isLongTerm(DateTime(2024, 6, 1), DateTime(2025, 6, 2)), isTrue);
    });

    test('sales before 23 July 2024 use the old rates', () {
      final s = engine.calculate(
          '2024-25', [buy('HDFCBANK', 10, 1000, '2024-04-05'), sell('HDFCBANK', 10, 1100, '2024-06-01')]);
      expect(s.matchedLots.first.ratePercent, 15);
      expect(s.shortTermTax, 150);
    });

    test('FIFO uses buys from earlier years and earlier sells consume lots', () {
      final s = engine.calculate('2025-26', [
        buy('RELIANCE', 10, 1000, '2023-05-01'),
        buy('RELIANCE', 10, 2000, '2024-05-01'),
        sell('RELIANCE', 10, 2500, '2024-09-01'),
        sell('RELIANCE', 10, 2500, '2025-06-01'),
      ]);
      expect(s.matchedLots, hasLength(1));
      expect(s.matchedLots.first.buyDate, DateTime.utc(2024, 5, 1));
      expect(s.matchedLots.first.gain, 5000);
      expect(s.matchedLots.first.longTerm, isTrue);
    });

    test('sell without a buy is left out with a warning', () {
      final s = engine.calculate('2025-26', [sell('ONGC', 5, 250, '2025-07-01')]);
      expect(s.totalTax, 0);
      expect(s.warnings.any((w) => w.contains('no matching buy')), isTrue);
    });

    test('same-day trades are flagged as intraday', () {
      final s = engine.calculate(
          '2025-26', [buy('TATASTEEL', 50, 150, '2025-07-01'), sell('TATASTEEL', 50, 152, '2025-07-01')]);
      expect(s.warnings.any((w) => w.contains('intraday')), isTrue);
    });

    test('rejects a malformed financial year', () {
      expect(() => engine.calculate('2025-27', []), throwsA(anything));
      expect(() => engine.calculate('FY25', []), throwsA(anything));
    });

    test('simulation shows the saving from waiting until long-term', () {
      final e = TaxEngine(clock: () => DateTime(2025, 12, 27, 12));
      final r = e.simulate([buy('ICICIBANK', 100, 1000, '2025-04-10')],
          rawSymbol: 'ICICIBANK', quantity: 100, sellPrice: 1100);
      expect(r.gain, 10000);
      expect(r.shortTermPart, 10000);
      expect(r.taxIfSoldToday, 2080);
      expect(r.longTermFrom, DateTime.utc(2026, 4, 11));
      expect(r.daysUntilLongTerm, 105);
      expect(r.taxIfSoldLongTerm, 0);
      expect(r.taxSavedByWaiting, 2080);
    });

    test('simulation warns when selling more than held', () {
      final e = TaxEngine(clock: () => DateTime(2025, 12, 27, 12));
      final r = e.simulate([buy('INFY', 5, 1400, '2025-05-01')], rawSymbol: 'INFY', quantity: 20, sellPrice: 1500);
      expect(r.warnings, isNotEmpty);
      expect(r.matchedLots.first.quantity, 5);
    });

    test('money uses Indian grouping and puts the sign first', () {
      expect(money(125000), '₹1,25,000.00');
      expect(money(-1800), '-₹1,800.00');
      expect(money(999.5), '₹999.50');
      expect(money(12345678), '₹1,23,45,678.00');
    });
  });

  test('stock symbols are normalised like the backend', () {
    expect(StockSymbols.normalise('reliance'), 'RELIANCE.NS');
    expect(StockSymbols.normalise('500325'), '500325.BO');
    expect(StockSymbols.normalise('infy.bo'), 'INFY.BO');
    expect(StockSymbols.ticker('^NSEI'), '^NSEI');
    expect(StockSymbols.exchange('TCS.BO'), 'BSE');
  });

  test('signals give a reading for a rising series', () {
    final closes = List.generate(120, (i) => 100 + i * 0.5 + (i % 3) * 0.2);
    final s = Signals.compute(closes: closes, price: closes.last, change1d: 0.4, change1w: 2, change1m: 8);
    expect(['BUY', 'HOLD', 'SELL'], contains(s.signal));
    expect(s.rsi, greaterThan(50));
    expect(s.riskScore, inInclusiveRange(1, 10));
    expect(s.explanation, contains('Overall signal'));
  });

  test('trades saved on the phone feed the tax summary', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalRepository();
    await repo.addTrade(symbol: 'INFY.NS', buy: true, quantity: 10, price: 100, date: DateTime(2025, 5, 1));
    await repo.addTrade(symbol: 'INFY', buy: false, quantity: 10, price: 150, date: DateTime(2025, 9, 1));
    expect(await repo.trades(fy: '2025-26'), hasLength(2));
    final s = await repo.taxSummary('2025-26');
    expect(s.totalTax, 104);
    final p = await repo.createPortfolio('Long term');
    expect((await repo.portfolios()).single.id, p.id);
    await repo.deletePortfolio(p.id);
    expect(await repo.portfolios(), isEmpty);
  });
}
