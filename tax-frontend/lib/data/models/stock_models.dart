double toDouble(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
double? toDoubleOrNull(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
int toInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

/// A market index such as NIFTY 50.
class IndexQuote {
  final String symbol;
  final String name;
  final double value;
  final double change;
  final double changePercent;

  IndexQuote({
    required this.symbol,
    required this.name,
    required this.value,
    required this.change,
    required this.changePercent,
  });

  factory IndexQuote.fromJson(Map<String, dynamic> j) => IndexQuote(
        symbol: j['symbol'] ?? '',
        name: j['name'] ?? '',
        value: toDouble(j['value']),
        change: toDouble(j['change']),
        changePercent: toDouble(j['changePercent']),
      );
}

/// One of today's biggest gainers or losers.
class Mover {
  final String stockId;
  final String symbol;
  final String name;
  final double price;
  final double changePercent;

  Mover({
    required this.stockId,
    required this.symbol,
    required this.name,
    required this.price,
    required this.changePercent,
  });

  factory Mover.fromJson(Map<String, dynamic> j) => Mover(
        stockId: j['stockId'] ?? '',
        symbol: j['symbol'] ?? '',
        name: j['name'] ?? '',
        price: toDouble(j['price']),
        changePercent: toDouble(j['changePercent']),
      );
}

class Movers {
  final List<Mover> gainers;
  final List<Mover> losers;

  Movers({required this.gainers, required this.losers});

  factory Movers.fromJson(Map<String, dynamic> j) => Movers(
        gainers: ((j['gainers'] as List?) ?? []).map((e) => Mover.fromJson(e)).toList(),
        losers: ((j['losers'] as List?) ?? []).map((e) => Mover.fromJson(e)).toList(),
      );
}

class SearchHit {
  final String stockId;
  final String symbol;
  final String name;
  final String exchange;

  SearchHit({required this.stockId, required this.symbol, required this.name, required this.exchange});

  factory SearchHit.fromJson(Map<String, dynamic> j) => SearchHit(
        stockId: j['stockId'] ?? '',
        symbol: j['symbol'] ?? '',
        name: j['name'] ?? '',
        exchange: j['exchange'] ?? '',
      );
}

class PriceSnapshot {
  final double price;
  final double previousClose;
  final double change;
  final double changePercent;
  final double? change1wPercent;
  final double? change1mPercent;
  final double? dayHigh;
  final double? dayLow;
  final int? volume;
  final double? week52High;
  final double? week52Low;

  PriceSnapshot({
    required this.price,
    required this.previousClose,
    required this.change,
    required this.changePercent,
    this.change1wPercent,
    this.change1mPercent,
    this.dayHigh,
    this.dayLow,
    this.volume,
    this.week52High,
    this.week52Low,
  });

  factory PriceSnapshot.fromJson(Map<String, dynamic> j) => PriceSnapshot(
        price: toDouble(j['price']),
        previousClose: toDouble(j['previousClose']),
        change: toDouble(j['change']),
        changePercent: toDouble(j['changePercent']),
        change1wPercent: toDoubleOrNull(j['change1wPercent']),
        change1mPercent: toDoubleOrNull(j['change1mPercent']),
        dayHigh: toDoubleOrNull(j['dayHigh']),
        dayLow: toDoubleOrNull(j['dayLow']),
        volume: j['volume'] == null ? null : toInt(j['volume']),
        week52High: toDoubleOrNull(j['week52High']),
        week52Low: toDoubleOrNull(j['week52Low']),
      );
}

class StockSignal {
  final String signal; // BUY, HOLD, SELL
  final String strength; // STRONG, MODERATE, WEAK
  final double? rsi;
  final double? macd;
  final double? macdSignal;
  final double? sma7;
  final double? sma30;
  final double? bollingerUpper;
  final double? bollingerLower;
  final double? momentumScore;
  final int riskScore;
  final String explanation;

  StockSignal({
    required this.signal,
    required this.strength,
    this.rsi,
    this.macd,
    this.macdSignal,
    this.sma7,
    this.sma30,
    this.bollingerUpper,
    this.bollingerLower,
    this.momentumScore,
    required this.riskScore,
    required this.explanation,
  });

  factory StockSignal.fromJson(Map<String, dynamic> j) => StockSignal(
        signal: j['signal'] ?? 'HOLD',
        strength: j['strength'] ?? '',
        rsi: toDoubleOrNull(j['rsi']),
        macd: toDoubleOrNull(j['macd']),
        macdSignal: toDoubleOrNull(j['macdSignal']),
        sma7: toDoubleOrNull(j['sma7']),
        sma30: toDoubleOrNull(j['sma30']),
        bollingerUpper: toDoubleOrNull(j['bollingerUpper']),
        bollingerLower: toDoubleOrNull(j['bollingerLower']),
        momentumScore: toDoubleOrNull(j['momentumScore']),
        riskScore: toInt(j['riskScore']),
        explanation: j['signalExplanation'] ?? '',
      );
}

/// A stock with its latest quote and signal. Watchlist entries have [tracked] true.
class Stock {
  final String stockId;
  final String symbol;
  final String name;
  final String exchange;
  final bool tracked;
  final PriceSnapshot? quote;
  final StockSignal? signal;

  Stock({
    required this.stockId,
    required this.symbol,
    required this.name,
    required this.exchange,
    required this.tracked,
    this.quote,
    this.signal,
  });

  factory Stock.fromJson(Map<String, dynamic> j) => Stock(
        stockId: j['stockId'] ?? '',
        symbol: j['symbol'] ?? '',
        name: j['name'] ?? '',
        exchange: j['exchange'] ?? '',
        tracked: j['isActive'] == true,
        quote: j['priceSnapshot'] == null ? null : PriceSnapshot.fromJson(j['priceSnapshot']),
        signal: j['signal'] == null ? null : StockSignal.fromJson(j['signal']),
      );
}

class Candle {
  final DateTime time;
  final double open;
  final double high;
  final double low;
  final double close;
  final int volume;

  Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  bool get isBullish => close >= open;

  factory Candle.fromJson(Map<String, dynamic> j) => Candle(
        time: DateTime.fromMillisecondsSinceEpoch(toInt(j['timestamp'])),
        open: toDouble(j['open']),
        high: toDouble(j['high']),
        low: toDouble(j['low']),
        close: toDouble(j['close']),
        volume: toInt(j['volume']),
      );
}

class CompareRow {
  final String stockId;
  final String symbol;
  final String name;
  final double price;
  final double changePercent;
  final double? change1mPercent;
  final double? week52High;
  final double? week52Low;
  final double? rsi;
  final String signal;
  final double? momentumScore;
  final int riskScore;

  CompareRow({
    required this.stockId,
    required this.symbol,
    required this.name,
    required this.price,
    required this.changePercent,
    this.change1mPercent,
    this.week52High,
    this.week52Low,
    this.rsi,
    required this.signal,
    this.momentumScore,
    required this.riskScore,
  });

  factory CompareRow.fromJson(Map<String, dynamic> j) => CompareRow(
        stockId: j['stockId'] ?? '',
        symbol: j['symbol'] ?? '',
        name: j['name'] ?? '',
        price: toDouble(j['price']),
        changePercent: toDouble(j['changePercent']),
        change1mPercent: toDoubleOrNull(j['change1mPercent']),
        week52High: toDoubleOrNull(j['week52High']),
        week52Low: toDoubleOrNull(j['week52Low']),
        rsi: toDoubleOrNull(j['rsi']),
        signal: j['signal'] ?? 'HOLD',
        momentumScore: toDoubleOrNull(j['momentumScore']),
        riskScore: toInt(j['riskScore']),
      );
}

class Alert {
  final String id;
  final String stockId;
  final String symbol;
  final String stockName;
  final String alertType; // PRICE_ABOVE, PRICE_BELOW
  final double targetPrice;
  final String notifyEmail;

  Alert({
    required this.id,
    required this.stockId,
    required this.symbol,
    required this.stockName,
    required this.alertType,
    required this.targetPrice,
    required this.notifyEmail,
  });

  bool get isAbove => alertType == 'PRICE_ABOVE';

  factory Alert.fromJson(Map<String, dynamic> j) => Alert(
        id: j['id'] ?? '',
        stockId: j['stockId'] ?? '',
        symbol: j['symbol'] ?? '',
        stockName: j['stockName'] ?? '',
        alertType: j['alertType'] ?? 'PRICE_ABOVE',
        targetPrice: toDouble(j['targetPrice']),
        notifyEmail: j['notifyEmail'] ?? '',
      );
}
