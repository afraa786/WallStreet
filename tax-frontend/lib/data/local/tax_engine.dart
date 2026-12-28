import 'dart:collection';
import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../services/api_client.dart' show ApiException;
import '../models/tax_models.dart';
import 'yahoo_client.dart';

/// Capital gains rules for listed equity shares with STT paid (sections 111A and 112A).
///
/// Held for more than 12 months: long-term. Sold on or after 23 July 2024: short-term 20%,
/// long-term 12.5% (15% and 10% before). Long-term gains up to ₹1.25 lakh a year are exempt
/// from FY 2024-25 (₹1 lakh before). 4% cess on the tax. Surcharge, the 87A rebate and the
/// 31 Jan 2018 grandfathering of cost are not applied.
class EquityTaxRules {
  EquityTaxRules._();

  static final newRatesFrom = DateTime.utc(2024, 7, 23);
  static final grandfatheringCutoff = DateTime.utc(2018, 2, 1);
  static const cessRate = 0.04;

  static DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// Calendar months later, clamped to the month's last day (31 Jan + 1 month = 28/29 Feb).
  static DateTime addMonths(DateTime d, int months) {
    final total = d.year * 12 + (d.month - 1) + months;
    final y = total ~/ 12, m = total % 12 + 1;
    final last = DateTime.utc(y, m + 1, 0).day;
    return DateTime.utc(y, m, math.min(d.day, last));
  }

  static bool isLongTerm(DateTime buy, DateTime sell) => day(sell).isAfter(addMonths(day(buy), 12));

  /// First date shares bought on [buy] can be sold as long-term.
  static DateTime longTermFrom(DateTime buy) => addMonths(day(buy), 12).add(const Duration(days: 1));

  static double ratePercent(bool longTerm, DateTime sell) {
    final newRates = !day(sell).isBefore(newRatesFrom);
    if (longTerm) return newRates ? 12.5 : 10;
    return newRates ? 20 : 15;
  }

  static double ltcgExemption(String fy) => startYear(fy) >= 2024 ? 125000 : 100000;

  static DateTime fyStart(String fy) => DateTime.utc(startYear(fy), 4, 1);

  static DateTime fyEnd(String fy) => DateTime.utc(startYear(fy) + 1, 3, 31);

  /// "2025-26" -> 2025.
  static int startYear(String fy) {
    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(fy)) {
      throw ApiException('Financial year must look like 2025-26, got: $fy');
    }
    final start = int.parse(fy.substring(0, 4));
    if ((start + 1) % 100 != int.parse(fy.substring(5))) {
      throw ApiException('Financial year must be consecutive years, e.g. 2025-26, got: $fy');
    }
    return start;
  }

  /// Indian financial year (April to March) containing [d], as "2025-26".
  static String financialYearOf(DateTime d) {
    final start = d.month >= 4 ? d.year : d.year - 1;
    return '$start-${((start + 1) % 100).toString().padLeft(2, '0')}';
  }
}

/// Rupees with Indian digit grouping and the sign first: -₹1,25,000.00
String money(double v) {
  final x = round2(v);
  final parts = x.abs().toStringAsFixed(2).split('.');
  final whole = parts[0];
  final sb = StringBuffer();
  if (whole.length > 3) {
    final head = whole.substring(0, whole.length - 3);
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i) % 2 == 0) sb.write(',');
      sb.write(head[i]);
    }
    sb.write(',${whole.substring(whole.length - 3)}');
  } else {
    sb.write(whole);
  }
  return '${x < 0 ? '-₹' : '₹'}$sb.${parts[1]}';
}

String _plain(double v) => v == v.roundToDouble() ? v.toInt().toString() : '$v';

final _dayFmt = DateFormat('d MMM yyyy');
String _d(DateTime d) => _dayFmt.format(d);

class _Lot {
  _Lot(this.qty, this.price, this.date);
  double qty;
  final double price;
  final DateTime date;
}

class _Match {
  _Match(this.sellId, this.lot);
  final String sellId;
  final MatchedLot lot;
}

class _Result {
  _Result(this.summary, this.matches);
  final TaxSummary summary;
  final List<_Match> matches;
}

/// Capital gains on listed shares, matched first-in first-out per stock. Every trade is replayed
/// in date order, so buys from earlier years are matched correctly; only sells inside the
/// requested financial year count towards that year's tax.
class TaxEngine {
  TaxEngine({DateTime Function()? clock}) : _now = clock ?? DateTime.now;
  final DateTime Function() _now;

  static const _simulatedId = 'simulated-sell';

  TaxSummary calculate(String fy, List<Trade> allTrades) => _calculate(fy, allTrades).summary;

  _Result _calculate(String fy, List<Trade> allTrades) {
    final fyStart = EquityTaxRules.fyStart(fy);
    final fyEnd = EquityTaxRules.fyEnd(fy);
    final steps = <String>['Financial year $fy (${_d(fyStart)} to ${_d(fyEnd)})'];
    final warnings = <String>[];

    final trades = allTrades.where((t) => !EquityTaxRules.day(t.timestamp).isAfter(fyEnd)).toList()
      ..sort((a, b) {
        final c = a.timestamp.compareTo(b.timestamp);
        if (c != 0) return c;
        return (a.isBuy ? 0 : 1).compareTo(b.isBuy ? 0 : 1);
      });

    final open = <String, ListQueue<_Lot>>{};
    final matches = <_Match>[];
    var totalSellValue = 0.0;
    var sellCount = 0;

    for (final t in trades) {
      final symbol = StockSymbols.ticker(t.symbol);
      final lots = open.putIfAbsent(symbol, () => ListQueue<_Lot>());
      final date = EquityTaxRules.day(t.timestamp);
      if (t.isBuy) {
        lots.addLast(_Lot(t.quantity, t.pricePerUnit, date));
        continue;
      }
      final inYear = !date.isBefore(fyStart);
      var toSell = t.quantity;
      if (inYear) {
        sellCount++;
        totalSellValue += t.quantity * t.pricePerUnit;
      }
      while (toSell > 0 && lots.isNotEmpty) {
        final lot = lots.first;
        final use = math.min(lot.qty, toSell);
        if (inYear) {
          final longTerm = EquityTaxRules.isLongTerm(lot.date, date);
          final gain = round2(use * (t.pricePerUnit - lot.price));
          matches.add(_Match(
            t.id,
            MatchedLot(
              symbol: symbol,
              quantity: use,
              buyDate: lot.date,
              buyPrice: lot.price,
              sellDate: date,
              sellPrice: t.pricePerUnit,
              daysHeld: date.difference(lot.date).inDays,
              longTerm: longTerm,
              gain: gain,
              ratePercent: EquityTaxRules.ratePercent(longTerm, date),
            ),
          ));
          if (lot.date == date) {
            warnings.add('$symbol: ${_plain(use)} shares bought and sold on ${_d(date)}. Same-day (intraday) trades '
                'are speculative business income, not capital gains; they are counted here as short-term.');
          }
          if (longTerm && lot.date.isBefore(EquityTaxRules.grandfatheringCutoff)) {
            warnings.add('$symbol: ${_plain(use)} shares were bought before 1 Feb 2018. Their cost can be raised to '
                'the 31 Jan 2018 price (grandfathering), which this report does not do, so the gain may be overstated.');
          }
        }
        lot.qty -= use;
        toSell -= use;
        if (lot.qty <= 0) lots.removeFirst();
      }
      if (toSell > 0 && inYear) {
        warnings.add('$symbol: ${_plain(toSell)} shares sold on ${_d(date)} have no matching buy and are left out. '
            'Add the buy trade.');
      }
    }

    // Gains by rate, highest rate first
    SplayTreeMap<double, double> buckets() => SplayTreeMap<double, double>((a, b) => b.compareTo(a));
    final stGains = buckets(), ltGains = buckets();
    var stLoss = 0.0, ltLoss = 0.0;
    for (final m in matches.map((m) => m.lot)) {
      if (m.gain >= 0) {
        final b = m.longTerm ? ltGains : stGains;
        b[m.ratePercent] = round2((b[m.ratePercent] ?? 0) + m.gain);
      } else if (m.longTerm) {
        ltLoss += -m.gain;
      } else {
        stLoss += -m.gain;
      }
    }
    stLoss = round2(stLoss);
    ltLoss = round2(ltLoss);
    final grossSt = _total(stGains), grossLt = _total(ltGains);
    steps.add('$sellCount sells matched to buys first-in first-out, ${matches.length} matches');
    steps.add('Short-term: gains ${money(grossSt)}, losses ${money(stLoss)}');
    steps.add('Long-term: gains ${money(grossLt)}, losses ${money(ltLoss)}');

    // Set-off: long-term losses only against long-term gains; short-term losses against
    // short-term first, then long-term. Highest rate first.
    final ltLossLeft = _offset(ltLoss, ltGains);
    var stLossLeft = _offset(stLoss, stGains);
    stLossLeft = _offset(stLossLeft, ltGains);
    if (ltLoss > 0 || stLoss > 0) {
      steps.add('Losses set off: long-term losses against long-term gains, short-term losses against '
          'short-term gains and then long-term gains');
    }
    final netSt = _total(stGains), netLt = _total(ltGains);
    steps.add('After set-off: short-term ${money(netSt)}, long-term ${money(netLt)}');

    final limit = EquityTaxRules.ltcgExemption(fy);
    final exemptionUsed = round2(limit - _offset(limit, ltGains));
    final taxableLt = _total(ltGains);
    steps.add('Long-term exemption: ${money(exemptionUsed)} of ${money(limit)} used, '
        'taxable long-term ${money(taxableLt)}');

    final stTax = _taxOn(stGains, steps, 'Short-term');
    final ltTax = _taxOn(ltGains, steps, 'Long-term');
    final base = round2(stTax + ltTax);
    final cess = round2(base * EquityTaxRules.cessRate);
    final totalTax = round2(base + cess);
    steps.add('Tax ${money(base)} + 4% cess ${money(cess)} = ${money(totalTax)}');
    if (stLossLeft > 0 || ltLossLeft > 0) {
      steps.add('Losses to carry forward: short-term ${money(stLossLeft)}, long-term ${money(ltLossLeft)} '
          '(up to 8 years, if you file your return on time)');
    }

    return _Result(
      TaxSummary(
        financialYear: fy,
        shortTermGain: grossSt,
        shortTermLoss: stLoss,
        longTermGain: grossLt,
        longTermLoss: ltLoss,
        netShortTermGain: netSt,
        netLongTermGain: netLt,
        ltcgExemptionUsed: exemptionUsed,
        ltcgExemptionLimit: limit,
        taxableLongTermGain: taxableLt,
        shortTermTax: stTax,
        longTermTax: ltTax,
        cess: cess,
        totalTax: totalTax,
        shortTermLossCarriedForward: round2(stLossLeft),
        longTermLossCarriedForward: round2(ltLossLeft),
        totalSellValue: round2(totalSellValue),
        sellCount: sellCount,
        matchedLots: matches.map((m) => m.lot).toList(),
        warnings: warnings,
        steps: steps,
      ),
      matches,
    );
  }

  /// Extra tax from selling [quantity] shares of [rawSymbol] at [sellPrice], today and once long-term.
  SaleSimulation simulate(List<Trade> trades,
      {required String rawSymbol, required double quantity, required double sellPrice}) {
    final symbol = StockSymbols.ticker(rawSymbol);
    final now = _now();
    final today = EquityTaxRules.day(now);
    final saleValue = round2(quantity * sellPrice);

    final todayOut = _extraSell(trades, symbol, quantity, sellPrice, DateTime(now.year, now.month, now.day, 23, 59));
    final lots = todayOut.lots;
    final matchedQty = lots.fold<double>(0, (a, l) => a + l.quantity);
    double sum(bool? longTerm) =>
        round2(lots.where((l) => longTerm == null || l.longTerm == longTerm).fold<double>(0, (a, l) => a + l.gain));
    final gain = sum(null), stPart = sum(false), ltPart = sum(true);

    final warnings = <String>[];
    if (matchedQty < quantity) {
      warnings.add('You have ${_plain(matchedQty)} $symbol shares on record but are selling ${_plain(quantity)}. '
          'Only ${_plain(matchedQty)} are matched to buys; log the missing buy trades for an accurate figure.');
    }

    DateTime? longTermFrom;
    for (final l in lots.where((l) => !l.longTerm)) {
      final from = EquityTaxRules.longTermFrom(l.buyDate);
      if (longTermFrom == null || from.isAfter(longTermFrom)) longTermFrom = from;
    }
    double? taxIfWait, saved;
    int? daysToWait;
    if (longTermFrom != null) {
      daysToWait = longTermFrom.difference(today).inDays;
      final wait = _extraSell(trades, symbol, quantity, sellPrice,
          DateTime(longTermFrom.year, longTermFrom.month, longTermFrom.day, 10));
      taxIfWait = wait.extraTax;
      saved = round2(todayOut.extraTax - taxIfWait);
    }

    final steps = <String>['Sell ${_plain(quantity)} $symbol at ${money(sellPrice)} = ${money(saleValue)}'];
    for (final l in lots) {
      steps.add('${_plain(l.quantity)} shares bought ${_d(l.buyDate)} at ${money(l.buyPrice)}, held ${l.daysHeld} days '
          '(${l.longTerm ? 'long-term' : 'short-term'}): gain ${money(l.gain)}');
    }
    steps.add('Short-term part ${money(stPart)}, long-term part ${money(ltPart)}');
    steps.add("This year's tax goes from ${money(todayOut.before)} to ${money(todayOut.after)}, "
        'so this sale adds ${money(todayOut.extraTax)} including cess');
    if (longTermFrom != null) {
      steps.add('Sold on ${_d(longTermFrom)} at the same price, it would add ${money(taxIfWait!)} instead');
    }

    return SaleSimulation(
      symbol: symbol,
      quantity: quantity,
      sellPrice: sellPrice,
      saleValue: saleValue,
      gain: gain,
      shortTermPart: stPart,
      longTermPart: ltPart,
      taxIfSoldToday: todayOut.extraTax,
      netAfterTax: round2(saleValue - todayOut.extraTax),
      longTermFrom: longTermFrom,
      daysUntilLongTerm: daysToWait,
      taxIfSoldLongTerm: taxIfWait,
      taxSavedByWaiting: saved,
      matchedLots: lots,
      warnings: warnings,
      steps: steps,
      recommendation: _recommend(gain, todayOut.extraTax, longTermFrom, daysToWait, saved),
    );
  }

  ({double before, double after, double extraTax, List<MatchedLot> lots}) _extraSell(
      List<Trade> trades, String symbol, double qty, double price, DateTime when) {
    final fy = EquityTaxRules.financialYearOf(when);
    final sell = Trade(
      id: _simulatedId,
      symbol: symbol,
      type: 'SELL',
      quantity: qty,
      pricePerUnit: price,
      totalAmount: qty * price,
      timestamp: when,
      financialYear: fy,
    );
    final before = _calculate(fy, trades).summary.totalTax;
    final after = _calculate(fy, [...trades, sell]);
    final lots = after.matches.where((m) => m.sellId == _simulatedId).map((m) => m.lot).toList();
    final afterTax = after.summary.totalTax;
    return (before: before, after: afterTax, extraTax: round2(afterTax - before), lots: lots);
  }

  /// Takes [amount] out of the buckets, highest rate first. Returns what could not be absorbed.
  static double _offset(double amount, SplayTreeMap<double, double> buckets) {
    var left = amount;
    for (final rate in buckets.keys.toList()) {
      if (left <= 0) break;
      final use = math.min(left, buckets[rate]!);
      buckets[rate] = round2(buckets[rate]! - use);
      left = round2(left - use);
    }
    return left;
  }

  static double _taxOn(SplayTreeMap<double, double> buckets, List<String> steps, String label) {
    var tax = 0.0;
    buckets.forEach((rate, amount) {
      if (amount <= 0) return;
      final t = round2(amount * rate / 100);
      final r = rate == rate.roundToDouble() ? rate.toInt().toString() : '$rate';
      steps.add('$label ${money(amount)} × $r% = ${money(t)}');
      tax += t;
    });
    return round2(tax);
  }

  static double _total(Map<double, double> b) => round2(b.values.fold(0.0, (a, v) => a + v));

  static String _recommend(double gain, double tax, DateTime? longTermFrom, int? days, double? saved) {
    if (gain < 0) {
      return 'This sale books a loss of ${money(-gain)}. It can be set off against your other capital gains '
          'this year, and what is left can be carried forward for 8 years.';
    }
    if (tax == 0) return 'No tax on this sale: the gain is covered by losses or by the yearly long-term exemption.';
    if (longTermFrom != null && saved != null && saved > 0) {
      return 'Selling today adds ${money(tax)} in tax. If you wait $days days, until ${_d(longTermFrom)}, the shares '
          'become long-term and you would save about ${money(saved)} at today\'s price.';
    }
    return 'Selling today adds ${money(tax)} in tax, including cess. Confirm with a chartered accountant before filing.';
  }
}
