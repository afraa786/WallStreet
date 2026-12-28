import 'stock_models.dart';

class Portfolio {
  final String id;
  final String name;
  final int holdingCount;

  Portfolio({required this.id, required this.name, required this.holdingCount});

  factory Portfolio.fromJson(Map<String, dynamic> j) => Portfolio(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        holdingCount: ((j['holdings'] as List?) ?? []).length,
      );
}

class HoldingPerformance {
  final String holdingId;
  final String stockId;
  final String symbol;
  final String stockName;
  final double quantity;
  final double buyPrice;
  final DateTime? buyDate;
  final double currentPrice;
  final double currentValue;
  final double invested;
  final double pnl;
  final double pnlPercent;
  final double dayChange;
  final double allocationPercent;
  final bool longTerm;

  HoldingPerformance({
    required this.holdingId,
    required this.stockId,
    required this.symbol,
    required this.stockName,
    required this.quantity,
    required this.buyPrice,
    this.buyDate,
    required this.currentPrice,
    required this.currentValue,
    required this.invested,
    required this.pnl,
    required this.pnlPercent,
    required this.dayChange,
    required this.allocationPercent,
    required this.longTerm,
  });

  factory HoldingPerformance.fromJson(Map<String, dynamic> j) => HoldingPerformance(
        holdingId: j['holdingId'] ?? '',
        stockId: j['stockId'] ?? '',
        symbol: j['symbol'] ?? '',
        stockName: j['stockName'] ?? '',
        quantity: toDouble(j['quantity']),
        buyPrice: toDouble(j['buyPrice']),
        buyDate: j['buyDate'] == null ? null : DateTime.tryParse(j['buyDate']),
        currentPrice: toDouble(j['currentPrice']),
        currentValue: toDouble(j['currentValue']),
        invested: toDouble(j['invested']),
        pnl: toDouble(j['pnl']),
        pnlPercent: toDouble(j['pnlPercent']),
        dayChange: toDouble(j['dayChange']),
        allocationPercent: toDouble(j['allocationPercent']),
        longTerm: j['longTerm'] == true,
      );
}

class PortfolioSummary {
  final String portfolioId;
  final String name;
  final double totalValue;
  final double totalInvested;
  final double totalPnl;
  final double totalPnlPercent;
  final double dayChange;
  final double dayChangePercent;
  final List<HoldingPerformance> holdings;

  PortfolioSummary({
    required this.portfolioId,
    required this.name,
    required this.totalValue,
    required this.totalInvested,
    required this.totalPnl,
    required this.totalPnlPercent,
    required this.dayChange,
    required this.dayChangePercent,
    required this.holdings,
  });

  factory PortfolioSummary.fromJson(Map<String, dynamic> j) => PortfolioSummary(
        portfolioId: j['portfolioId'] ?? '',
        name: j['portfolioName'] ?? '',
        totalValue: toDouble(j['totalValue']),
        totalInvested: toDouble(j['totalInvested']),
        totalPnl: toDouble(j['totalPnl']),
        totalPnlPercent: toDouble(j['totalPnlPercent']),
        dayChange: toDouble(j['dayChange']),
        dayChangePercent: toDouble(j['dayChangePercent']),
        holdings: ((j['holdings'] as List?) ?? []).map((e) => HoldingPerformance.fromJson(e)).toList(),
      );
}

class ValuePoint {
  final DateTime date;
  final double value;

  ValuePoint(this.date, this.value);

  factory ValuePoint.fromJson(Map<String, dynamic> j) =>
      ValuePoint(DateTime.parse(j['date']), toDouble(j['totalValue']));
}
