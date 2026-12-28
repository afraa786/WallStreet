import 'stock_models.dart';

class Trade {
  final String id;
  final String symbol;
  final String type; // BUY, SELL
  final double quantity;
  final double pricePerUnit;
  final double totalAmount;
  final DateTime timestamp;
  final String financialYear;
  final String? broker;
  final String? notes;

  Trade({
    required this.id,
    required this.symbol,
    required this.type,
    required this.quantity,
    required this.pricePerUnit,
    required this.totalAmount,
    required this.timestamp,
    required this.financialYear,
    this.broker,
    this.notes,
  });

  bool get isBuy => type == 'BUY';

  factory Trade.fromJson(Map<String, dynamic> j) => Trade(
        id: j['id'] ?? '',
        symbol: j['symbol'] ?? '',
        type: j['type'] ?? 'BUY',
        quantity: toDouble(j['quantity']),
        pricePerUnit: toDouble(j['pricePerUnit']),
        totalAmount: toDouble(j['totalAmount']),
        timestamp: DateTime.tryParse(j['timestamp'] ?? '') ?? DateTime.now(),
        financialYear: j['financialYear'] ?? '',
        broker: j['broker'],
        notes: j['notes'],
      );
}

/// One sell matched against the buy it came from (FIFO).
class MatchedLot {
  final String symbol;
  final double quantity;
  final DateTime buyDate;
  final double buyPrice;
  final DateTime sellDate;
  final double sellPrice;
  final int daysHeld;
  final bool longTerm;
  final double gain;
  final double ratePercent;

  MatchedLot({
    required this.symbol,
    required this.quantity,
    required this.buyDate,
    required this.buyPrice,
    required this.sellDate,
    required this.sellPrice,
    required this.daysHeld,
    required this.longTerm,
    required this.gain,
    required this.ratePercent,
  });

  factory MatchedLot.fromJson(Map<String, dynamic> j) => MatchedLot(
        symbol: j['symbol'] ?? '',
        quantity: toDouble(j['quantity']),
        buyDate: DateTime.parse(j['buyDate']),
        buyPrice: toDouble(j['buyPrice']),
        sellDate: DateTime.parse(j['sellDate']),
        sellPrice: toDouble(j['sellPrice']),
        daysHeld: toInt(j['daysHeld']),
        longTerm: j['longTerm'] == true,
        gain: toDouble(j['gain']),
        ratePercent: toDouble(j['ratePercent']),
      );
}

class TaxSummary {
  final String financialYear;
  final double shortTermGain;
  final double shortTermLoss;
  final double longTermGain;
  final double longTermLoss;
  final double netShortTermGain;
  final double netLongTermGain;
  final double ltcgExemptionUsed;
  final double ltcgExemptionLimit;
  final double taxableLongTermGain;
  final double shortTermTax;
  final double longTermTax;
  final double cess;
  final double totalTax;
  final double shortTermLossCarriedForward;
  final double longTermLossCarriedForward;
  final double totalSellValue;
  final int sellCount;
  final List<MatchedLot> matchedLots;
  final List<String> warnings;
  final List<String> steps;

  TaxSummary({
    required this.financialYear,
    required this.shortTermGain,
    required this.shortTermLoss,
    required this.longTermGain,
    required this.longTermLoss,
    required this.netShortTermGain,
    required this.netLongTermGain,
    required this.ltcgExemptionUsed,
    required this.ltcgExemptionLimit,
    required this.taxableLongTermGain,
    required this.shortTermTax,
    required this.longTermTax,
    required this.cess,
    required this.totalTax,
    required this.shortTermLossCarriedForward,
    required this.longTermLossCarriedForward,
    required this.totalSellValue,
    required this.sellCount,
    required this.matchedLots,
    required this.warnings,
    required this.steps,
  });

  factory TaxSummary.fromJson(Map<String, dynamic> j) => TaxSummary(
        financialYear: j['financialYear'] ?? '',
        shortTermGain: toDouble(j['shortTermGain']),
        shortTermLoss: toDouble(j['shortTermLoss']),
        longTermGain: toDouble(j['longTermGain']),
        longTermLoss: toDouble(j['longTermLoss']),
        netShortTermGain: toDouble(j['netShortTermGain']),
        netLongTermGain: toDouble(j['netLongTermGain']),
        ltcgExemptionUsed: toDouble(j['ltcgExemptionUsed']),
        ltcgExemptionLimit: toDouble(j['ltcgExemptionLimit']),
        taxableLongTermGain: toDouble(j['taxableLongTermGain']),
        shortTermTax: toDouble(j['shortTermTax']),
        longTermTax: toDouble(j['longTermTax']),
        cess: toDouble(j['cess']),
        totalTax: toDouble(j['totalTax']),
        shortTermLossCarriedForward: toDouble(j['shortTermLossCarriedForward']),
        longTermLossCarriedForward: toDouble(j['longTermLossCarriedForward']),
        totalSellValue: toDouble(j['totalSellValue']),
        sellCount: toInt(j['sellCount']),
        matchedLots: ((j['matchedLots'] as List?) ?? []).map((e) => MatchedLot.fromJson(e)).toList(),
        warnings: ((j['warnings'] as List?) ?? []).map((e) => '$e').toList(),
        steps: ((j['calculationSteps'] as List?) ?? []).map((e) => '$e').toList(),
      );
}

class SaleSimulation {
  final String symbol;
  final double quantity;
  final double sellPrice;
  final double saleValue;
  final double gain;
  final double shortTermPart;
  final double longTermPart;
  final double taxIfSoldToday;
  final double netAfterTax;
  final DateTime? longTermFrom;
  final int? daysUntilLongTerm;
  final double? taxIfSoldLongTerm;
  final double? taxSavedByWaiting;
  final List<MatchedLot> matchedLots;
  final List<String> warnings;
  final List<String> steps;
  final String recommendation;

  SaleSimulation({
    required this.symbol,
    required this.quantity,
    required this.sellPrice,
    required this.saleValue,
    required this.gain,
    required this.shortTermPart,
    required this.longTermPart,
    required this.taxIfSoldToday,
    required this.netAfterTax,
    this.longTermFrom,
    this.daysUntilLongTerm,
    this.taxIfSoldLongTerm,
    this.taxSavedByWaiting,
    required this.matchedLots,
    required this.warnings,
    required this.steps,
    required this.recommendation,
  });

  factory SaleSimulation.fromJson(Map<String, dynamic> j) => SaleSimulation(
        symbol: j['symbol'] ?? '',
        quantity: toDouble(j['quantity']),
        sellPrice: toDouble(j['sellPrice']),
        saleValue: toDouble(j['saleValue']),
        gain: toDouble(j['gain']),
        shortTermPart: toDouble(j['shortTermPart']),
        longTermPart: toDouble(j['longTermPart']),
        taxIfSoldToday: toDouble(j['taxIfSoldToday']),
        netAfterTax: toDouble(j['netAfterTax']),
        longTermFrom: j['longTermFrom'] == null ? null : DateTime.tryParse(j['longTermFrom']),
        daysUntilLongTerm: j['daysUntilLongTerm'] == null ? null : toInt(j['daysUntilLongTerm']),
        taxIfSoldLongTerm: toDoubleOrNull(j['taxIfSoldLongTerm']),
        taxSavedByWaiting: toDoubleOrNull(j['taxSavedByWaiting']),
        matchedLots: ((j['matchedLots'] as List?) ?? []).map((e) => MatchedLot.fromJson(e)).toList(),
        warnings: ((j['warnings'] as List?) ?? []).map((e) => '$e').toList(),
        steps: ((j['calculationSteps'] as List?) ?? []).map((e) => '$e').toList(),
        recommendation: j['recommendation'] ?? '',
      );
}
