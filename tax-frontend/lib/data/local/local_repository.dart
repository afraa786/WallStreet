import 'package:printing/printing.dart';

import '../../services/api_client.dart' show ApiException;
import '../models/portfolio_models.dart';
import '../models/stock_models.dart';
import '../models/tax_models.dart';
import '../repositories/wallstreet_repository.dart';
import 'local_store.dart';
import 'signals.dart';
import 'tax_engine.dart';
import 'tax_report_pdf.dart';
import 'yahoo_client.dart';

/// Runs the whole app on the phone: prices come straight from Yahoo Finance, and the
/// watchlist, portfolios, alerts and trades are stored on the device. No server needed.
class LocalRepository implements WallStreetRepository {
  LocalRepository({YahooClient? yahoo, LocalStore? store, TaxEngine? engine})
      : yahoo = yahoo ?? YahooClient(),
        store = store ?? LocalStore(),
        engine = engine ?? TaxEngine();

  final YahooClient yahoo;
  final LocalStore store;
  final TaxEngine engine;

  /// Daily candles used for signals: enough for SMA30, MACD (26 + 9) and Bollinger bands.
  static const _signalRange = '6mo';
  static const _chartRanges = {'5d', '1mo', '3mo', '6mo', '1y', '2y', '5y'};

  static const indexNames = {
    '^NSEI': 'NIFTY 50',
    '^BSESN': 'SENSEX',
    '^NSEBANK': 'BANK NIFTY',
    '^CNXIT': 'NIFTY IT',
  };

  /// NIFTY 50 constituents, the universe for top gainers and losers.
  static const nifty50 = [
    'ADANIENT', 'ADANIPORTS', 'APOLLOHOSP', 'ASIANPAINT', 'AXISBANK', 'BAJAJ-AUTO', 'BAJFINANCE', //
    'BAJAJFINSV', 'BEL', 'BHARTIARTL', 'CIPLA', 'COALINDIA', 'DRREDDY', 'EICHERMOT', 'ETERNAL',
    'GRASIM', 'HCLTECH', 'HDFCBANK', 'HDFCLIFE', 'HINDALCO', 'HINDUNILVR', 'ICICIBANK', 'INDIGO',
    'INFY', 'ITC', 'JIOFIN', 'JSWSTEEL', 'KOTAKBANK', 'LT', 'M&M', 'MARUTI', 'MAXHEALTH',
    'NESTLEIND', 'NTPC', 'ONGC', 'POWERGRID', 'RELIANCE', 'SBILIFE', 'SBIN', 'SHRIRAMFIN',
    'SUNPHARMA', 'TATACONSUM', 'TMPV', 'TATASTEEL', 'TCS', 'TECHM', 'TITAN', 'TRENT',
    'ULTRACEMCO', 'WIPRO',
  ];

  @override
  bool get alertsByEmail => false;

  // ── Market ──────────────────────────────────────────────────────────────────

  @override
  Future<List<IndexQuote>> indices() async {
    final charts = await yahoo.charts(indexNames.keys.toList(), '5d', '1d');
    if (charts.isEmpty) throw ApiException('Market data is unavailable right now. Try again shortly.');
    return charts.values
        .map((c) => IndexQuote(
              symbol: c.stockId,
              name: indexNames[c.stockId] ?? c.name,
              value: c.price,
              change: c.change,
              changePercent: c.changePercent,
            ))
        .toList();
  }

  @override
  Future<Movers> movers() async {
    final charts = await yahoo.charts(nifty50.map(StockSymbols.normalise).toList(), '5d', '1d');
    final all = charts.values
        .map((c) => Mover(
              stockId: c.stockId,
              symbol: StockSymbols.ticker(c.stockId),
              name: c.name,
              price: c.price,
              changePercent: c.changePercent,
            ))
        .toList()
      ..sort((a, b) => b.changePercent.compareTo(a.changePercent));
    return Movers(
      gainers: all.where((m) => m.changePercent > 0).take(5).toList(),
      losers: all.reversed.where((m) => m.changePercent < 0).take(5).toList(),
    );
  }

  // ── Stocks ──────────────────────────────────────────────────────────────────

  @override
  Future<List<SearchHit>> search(String q) async => (await yahoo.search(q.trim()))
      .map((h) => SearchHit(stockId: h.stockId, symbol: h.symbol, name: h.name, exchange: h.exchange))
      .toList();

  @override
  Future<List<Stock>> watchlist() async {
    final list = await store.watchlist();
    final charts = await yahoo.charts(list.map((e) => '${e['stockId']}').toList(), _signalRange, '1d');
    return list.map((e) {
      final c = charts[e['stockId']];
      if (c != null) return _stock(c, tracked: true);
      return Stock(
        stockId: '${e['stockId']}',
        symbol: '${e['symbol']}',
        name: '${e['name']}',
        exchange: '${e['exchange']}',
        tracked: true,
      );
    }).toList();
  }

  @override
  Future<Stock> stock(String stockId) async {
    final c = await yahoo.chart(stockId, _signalRange, '1d');
    final tracked = (await store.watchlist()).any((e) => e['stockId'] == c.stockId);
    return _stock(c, tracked: tracked);
  }

  @override
  Future<Stock> track(String rawId) async {
    final id = StockSymbols.normalise(rawId);
    if (id.isEmpty || id.startsWith('^')) {
      throw ApiException('Enter an NSE or BSE stock, e.g. RELIANCE or INFY.BO');
    }
    final c = await yahoo.chart(id, _signalRange, '1d');
    await _ensureTracked(c);
    return _stock(c, tracked: true);
  }

  @override
  Future<void> untrack(String rawId) async {
    final id = StockSymbols.normalise(rawId);
    final list = await store.watchlist();
    list.removeWhere((e) => e['stockId'] == id);
    await store.saveWatchlist(list);
  }

  @override
  Future<List<Candle>> candles(String stockId, String range) async {
    final r = _chartRanges.contains(range) ? range : '1mo';
    return (await yahoo.chart(stockId, r, r == '5y' ? '1wk' : '1d')).candles;
  }

  @override
  Future<List<CompareRow>> compare(List<String> ids) async {
    final norm = ids.map(StockSymbols.normalise).where((s) => s.isNotEmpty).toSet().toList();
    final rows = (await yahoo.charts(norm, _signalRange, '1d')).values.map((c) {
      final s = _signal(c);
      return CompareRow(
        stockId: c.stockId,
        symbol: StockSymbols.ticker(c.stockId),
        name: c.name,
        price: c.price,
        changePercent: c.changePercent,
        change1mPercent: c.changePercentOver(21),
        week52High: c.week52High,
        week52Low: c.week52Low,
        rsi: s.rsi,
        signal: s.signal,
        momentumScore: s.momentumScore,
        riskScore: s.riskScore,
      );
    }).toList()
      ..sort((a, b) => (b.momentumScore ?? -1e9).compareTo(a.momentumScore ?? -1e9));
    return rows;
  }

  // ── Portfolio ───────────────────────────────────────────────────────────────

  @override
  Future<List<Portfolio>> portfolios() async => (await store.portfolios())
      .map((p) => Portfolio(id: '${p['id']}', name: '${p['name']}', holdingCount: _holdings(p).length))
      .toList();

  @override
  Future<Portfolio> createPortfolio(String name) async {
    final n = name.trim();
    if (n.isEmpty) throw ApiException('Enter a portfolio name.');
    final list = await store.portfolios();
    final p = {'id': LocalStore.newId(), 'name': n, 'holdings': <Map<String, dynamic>>[]};
    list.add(p);
    await store.savePortfolios(list);
    return Portfolio(id: p['id'] as String, name: n, holdingCount: 0);
  }

  @override
  Future<void> deletePortfolio(String id) async {
    final list = await store.portfolios();
    list.removeWhere((p) => p['id'] == id);
    await store.savePortfolios(list);
  }

  @override
  Future<void> addHolding(String portfolioId,
      {required String stockId, required int quantity, required double buyPrice, required DateTime buyDate}) async {
    if (quantity <= 0) throw ApiException('Quantity must be at least 1.');
    if (buyPrice <= 0) throw ApiException('Enter the price you paid.');
    if (buyDate.isAfter(DateTime.now())) throw ApiException('Buy date cannot be in the future.');
    final list = await store.portfolios();
    final p = _find(list, portfolioId);
    final c = await yahoo.chart(stockId, _signalRange, '1d');
    await _ensureTracked(c);
    _holdings(p).add({
      'holdingId': LocalStore.newId(),
      'stockId': c.stockId,
      'symbol': StockSymbols.ticker(c.stockId),
      'stockName': c.name,
      'quantity': quantity,
      'buyPrice': buyPrice,
      'buyDate': _isoDay(buyDate),
    });
    await store.savePortfolios(list);
  }

  @override
  Future<void> removeHolding(String portfolioId, String holdingId) async {
    final list = await store.portfolios();
    final holdings = _holdings(_find(list, portfolioId));
    final before = holdings.length;
    holdings.removeWhere((h) => h['holdingId'] == holdingId);
    if (holdings.length == before) throw ApiException('Holding not found.');
    await store.savePortfolios(list);
  }

  @override
  Future<PortfolioSummary> portfolioSummary(String id) async {
    final p = _find(await store.portfolios(), id);
    final holdings = _holdings(p);
    final charts = await yahoo.charts(holdings.map((h) => '${h['stockId']}').toSet().toList(), '5d', '1d');
    final today = DateTime.now();

    var totalValue = 0.0, totalInvested = 0.0, totalPrev = 0.0;
    final rows = <HoldingPerformance>[];
    for (final h in holdings) {
      final c = charts[h['stockId']];
      final qty = toDouble(h['quantity']);
      final buy = toDouble(h['buyPrice']);
      final price = c?.price ?? buy;
      final prev = c?.previousClose ?? price;
      final invested = qty * buy, value = qty * price, pnl = value - invested;
      final buyDate = DateTime.tryParse('${h['buyDate']}');
      totalValue += value;
      totalInvested += invested;
      totalPrev += qty * prev;
      rows.add(HoldingPerformance(
        holdingId: '${h['holdingId']}',
        stockId: '${h['stockId']}',
        symbol: '${h['symbol']}',
        stockName: '${h['stockName']}',
        quantity: qty,
        buyPrice: buy,
        buyDate: buyDate,
        currentPrice: price,
        currentValue: round2(value),
        invested: round2(invested),
        pnl: round2(pnl),
        pnlPercent: _pct(pnl, invested),
        dayChange: round2(qty * (price - prev)),
        allocationPercent: 0,
        longTerm: buyDate != null && EquityTaxRules.isLongTerm(buyDate, today),
      ));
    }
    final withAlloc = rows
        .map((r) => HoldingPerformance(
              holdingId: r.holdingId,
              stockId: r.stockId,
              symbol: r.symbol,
              stockName: r.stockName,
              quantity: r.quantity,
              buyPrice: r.buyPrice,
              buyDate: r.buyDate,
              currentPrice: r.currentPrice,
              currentValue: r.currentValue,
              invested: r.invested,
              pnl: r.pnl,
              pnlPercent: r.pnlPercent,
              dayChange: r.dayChange,
              allocationPercent: _pct(r.currentValue, totalValue),
              longTerm: r.longTerm,
            ))
        .toList()
      ..sort((a, b) => b.currentValue.compareTo(a.currentValue));
    final totalPnl = totalValue - totalInvested, dayChange = totalValue - totalPrev;
    return PortfolioSummary(
      portfolioId: '${p['id']}',
      name: '${p['name']}',
      totalValue: round2(totalValue),
      totalInvested: round2(totalInvested),
      totalPnl: round2(totalPnl),
      totalPnlPercent: _pct(totalPnl, totalInvested),
      dayChange: round2(dayChange),
      dayChangePercent: _pct(dayChange, totalPrev),
      holdings: withAlloc,
    );
  }

  /// Value at each day's close for the last [days] days. Holdings count from their buy date.
  @override
  Future<List<ValuePoint>> portfolioHistory(String id, int days) async {
    final holdings = _holdings(_find(await store.portfolios(), id));
    final span = days.clamp(7, 730);
    final range = span <= 30 ? '1mo' : span <= 90 ? '3mo' : span <= 180 ? '6mo' : span <= 365 ? '1y' : '2y';
    final charts = await yahoo.charts(holdings.map((h) => '${h['stockId']}').toSet().toList(), range, '1d');

    DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
    final now = dayOf(DateTime.now());
    final out = <ValuePoint>[];
    for (var i = span - 1; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      var total = 0.0;
      for (final h in holdings) {
        final bought = DateTime.tryParse('${h['buyDate']}');
        if (bought != null && dayOf(bought).isAfter(day)) continue;
        double price = toDouble(h['buyPrice']);
        for (final c in charts[h['stockId']]?.candles ?? const <Candle>[]) {
          if (dayOf(c.time).isAfter(day)) break;
          price = c.close;
        }
        total += toDouble(h['quantity']) * price;
      }
      out.add(ValuePoint(day, round2(total)));
    }
    return out;
  }

  // ── Alerts ──────────────────────────────────────────────────────────────────

  @override
  Future<List<Alert>> alerts() async => (await store.alerts()).map(Alert.fromJson).toList();

  @override
  Future<void> createAlert(
      {required String stockId, required bool above, required double target, required String email}) async {
    if (target <= 0) throw ApiException('Enter a target price.');
    final c = await yahoo.chart(stockId, _signalRange, '1d');
    await _ensureTracked(c);
    final list = await store.alerts();
    list.add({
      'id': LocalStore.newId(),
      'stockId': c.stockId,
      'symbol': StockSymbols.ticker(c.stockId),
      'stockName': c.name,
      'alertType': above ? 'PRICE_ABOVE' : 'PRICE_BELOW',
      'targetPrice': target,
      'notifyEmail': email.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    });
    await store.saveAlerts(list);
  }

  @override
  Future<void> deleteAlert(String id) async {
    final list = await store.alerts();
    list.removeWhere((a) => a['id'] == id);
    await store.saveAlerts(list);
  }

  /// Checks every alert against the latest price. Alerts that hit are removed and returned with that price.
  Future<List<(Alert, double)>> checkAlerts() async {
    final list = await store.alerts();
    if (list.isEmpty) return [];
    final charts = await yahoo.charts(list.map((a) => '${a['stockId']}').toSet().toList(), '5d', '1d');
    final hits = <(Alert, double)>[];
    list.removeWhere((raw) {
      final a = Alert.fromJson(raw);
      final price = charts[a.stockId]?.price;
      if (price == null) return false;
      final hit = a.isAbove ? price >= a.targetPrice : price <= a.targetPrice;
      if (hit) hits.add((a, price));
      return hit;
    });
    if (hits.isNotEmpty) await store.saveAlerts(list);
    return hits;
  }

  // ── Trades and tax ──────────────────────────────────────────────────────────

  Future<List<Trade>> _allTrades() async => (await store.trades()).map(Trade.fromJson).toList();

  @override
  Future<List<Trade>> trades({String? fy}) async {
    final all = await _allTrades();
    final list = fy == null ? all : all.where((t) => t.financialYear == fy).toList();
    return list..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  @override
  Future<void> addTrade({
    required String symbol,
    required bool buy,
    required int quantity,
    required double price,
    required DateTime date,
    String? broker,
    String? notes,
  }) async {
    final ticker = StockSymbols.ticker(symbol);
    if (ticker.isEmpty || ticker.startsWith('^')) throw ApiException('Enter an NSE or BSE stock symbol.');
    if (quantity <= 0) throw ApiException('Quantity must be at least 1.');
    if (price <= 0) throw ApiException('Enter the price per share.');
    if (date.isAfter(DateTime.now())) throw ApiException('Trade date cannot be in the future.');
    final when = DateTime(date.year, date.month, date.day, 10);
    final list = await store.trades();
    list.add({
      'id': LocalStore.newId(),
      'symbol': ticker,
      'type': buy ? 'BUY' : 'SELL',
      'quantity': quantity,
      'pricePerUnit': price,
      'totalAmount': round2(quantity * price),
      'timestamp': '${_isoDay(when)}T10:00:00',
      'financialYear': EquityTaxRules.financialYearOf(when),
      if (broker != null && broker.trim().isNotEmpty) 'broker': broker.trim(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    await store.saveTrades(list);
  }

  @override
  Future<void> deleteTrade(String id) async {
    final list = await store.trades();
    list.removeWhere((t) => t['id'] == id);
    await store.saveTrades(list);
  }

  @override
  Future<TaxSummary> taxSummary(String fy) async => engine.calculate(fy, await _allTrades());

  @override
  Future<SaleSimulation> simulate({required String symbol, required int quantity, required double sellPrice}) async {
    if (quantity <= 0) throw ApiException('Quantity must be at least 1.');
    if (sellPrice <= 0) throw ApiException('Enter a sell price.');
    return engine.simulate(await _allTrades(),
        rawSymbol: symbol, quantity: quantity.toDouble(), sellPrice: sellPrice);
  }

  @override
  Future<void> openTaxReport(String fy) async {
    final bytes = await buildTaxReportPdf(await taxSummary(fy));
    await Printing.sharePdf(bytes: bytes, filename: 'wallstreet-capital-gains-$fy.pdf');
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Future<void> _ensureTracked(ChartData c) async {
    final list = await store.watchlist();
    if (list.any((e) => e['stockId'] == c.stockId)) return;
    list.add({
      'stockId': c.stockId,
      'symbol': StockSymbols.ticker(c.stockId),
      'name': c.name,
      'exchange': c.exchange,
    });
    await store.saveWatchlist(list);
  }

  StockSignal _signal(ChartData c) => Signals.compute(
        closes: c.closes,
        price: c.price,
        change1d: c.changePercent,
        change1w: c.changePercentOver(5) ?? 0,
        change1m: c.changePercentOver(21) ?? 0,
      );

  Stock _stock(ChartData c, {required bool tracked}) => Stock(
        stockId: c.stockId,
        symbol: StockSymbols.ticker(c.stockId),
        name: c.name,
        exchange: c.exchange,
        tracked: tracked,
        quote: PriceSnapshot(
          price: c.price,
          previousClose: c.previousClose ?? c.price,
          change: c.change,
          changePercent: c.changePercent,
          change1wPercent: c.changePercentOver(5),
          change1mPercent: c.changePercentOver(21),
          dayHigh: c.dayHigh,
          dayLow: c.dayLow,
          volume: c.volume,
          week52High: c.week52High,
          week52Low: c.week52Low,
        ),
        signal: _signal(c),
      );

  static Map<String, dynamic> _find(List<Map<String, dynamic>> list, String id) =>
      list.firstWhere((p) => p['id'] == id, orElse: () => throw ApiException('Portfolio not found.'));

  static List<dynamic> _holdings(Map<String, dynamic> p) => (p['holdings'] as List?) ?? (p['holdings'] = <dynamic>[]);

  static double _pct(double part, double whole) => whole == 0 ? 0 : round2(part * 100 / whole);

  static String _isoDay(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
