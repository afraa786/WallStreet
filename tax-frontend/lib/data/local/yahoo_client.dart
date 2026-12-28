import 'package:dio/dio.dart';

import '../../services/api_client.dart' show ApiException;
import '../models/stock_models.dart';

/// Stock ids are Yahoo Finance symbols: "RELIANCE.NS" (NSE), "500325.BO" (BSE), "^NSEI" (index).
class StockSymbols {
  StockSymbols._();

  /// "reliance" -> "RELIANCE.NS", "500325" -> "500325.BO", "infy.bo" -> "INFY.BO".
  static String normalise(String raw) {
    final s = raw.trim().toUpperCase().replaceAll(' ', '-');
    if (s.isEmpty) return s;
    if (s.startsWith('^') || s.endsWith('.NS') || s.endsWith('.BO')) return s;
    if (RegExp(r'^\d{6}$').hasMatch(s)) return '$s.BO'; // BSE scrip code
    return '$s.NS';
  }

  /// "RELIANCE.NS" -> "RELIANCE". Indices keep their caret.
  static String ticker(String stockId) {
    final s = normalise(stockId);
    return s.endsWith('.NS') || s.endsWith('.BO') ? s.substring(0, s.length - 3) : s;
  }

  /// NSE, BSE or INDEX.
  static String exchange(String stockId) {
    final s = normalise(stockId);
    if (s.startsWith('^')) return 'INDEX';
    return s.endsWith('.BO') ? 'BSE' : 'NSE';
  }
}

double round2(double v) => (v * 100).roundToDouble() / 100;

/// One Yahoo chart response: the latest quote plus candles.
class ChartData {
  ChartData({
    required this.stockId,
    required this.name,
    required this.exchange,
    required this.price,
    required this.previousClose,
    this.dayHigh,
    this.dayLow,
    this.volume,
    this.week52High,
    this.week52Low,
    required this.candles,
  });

  final String stockId;
  final String name;
  final String exchange;
  final double price;
  final double? previousClose;
  final double? dayHigh;
  final double? dayLow;
  final int? volume;
  final double? week52High;
  final double? week52Low;
  final List<Candle> candles;

  double get change => previousClose == null ? 0 : round2(price - previousClose!);

  double get changePercent => _percentFrom(previousClose);

  /// Percent change from the close [tradingDays] sessions ago, or null without enough history.
  double? changePercentOver(int tradingDays) {
    if (candles.length <= tradingDays) return null;
    return _percentFrom(candles[candles.length - 1 - tradingDays].close);
  }

  List<double> get closes => candles.map((c) => c.close).toList();

  double _percentFrom(double? base) {
    if (base == null || base == 0) return 0;
    return round2((price - base) * 100 / base);
  }
}

class YahooSearchHit {
  YahooSearchHit(this.stockId, this.symbol, this.name, this.exchange);
  final String stockId;
  final String symbol;
  final String name;
  final String exchange;
}

/// NSE and BSE prices straight from Yahoo Finance's public chart and search endpoints. No key needed.
/// Responses are kept for a minute so moving between screens does not refetch everything.
class YahooClient {
  YahooClient({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://query1.finance.yahoo.com',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {
                'User-Agent':
                    'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36',
                'Accept': 'application/json',
              },
            ));

  final Dio _dio;
  static const _ttl = Duration(seconds: 60);
  final Map<String, (DateTime, ChartData)> _cache = {};

  static const _indianExchanges = {'NSI', 'BSE'};
  static const _listedTypes = {'EQUITY', 'ETF'};

  /// [range]: 5d, 1mo, 3mo, 6mo, 1y, 2y, 5y. [interval]: 1d or 1wk.
  Future<ChartData> chart(String rawId, String range, String interval) async {
    final id = StockSymbols.normalise(rawId);
    final key = '$id|$range|$interval';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < _ttl) return hit.$2;

    Response<dynamic>? res;
    for (var attempt = 0;; attempt++) {
      try {
        res = await _dio.get('/v8/finance/chart/${Uri.encodeComponent(id)}',
            queryParameters: {'range': range, 'interval': interval});
        break;
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 404) throw ApiException('Stock not found: ${StockSymbols.ticker(id)}');
        if (status == 429) throw ApiException('Market data limit reached. Try again in a minute.');
        final retry = status == null || status >= 500;
        if (retry && attempt < 2) {
          await Future<void>.delayed(Duration(milliseconds: 600 * (attempt + 1)));
          continue;
        }
        throw ApiException(status == null
            ? 'No internet connection. Check your network and try again.'
            : 'Market data is unavailable right now. Try again shortly.');
      }
    }
    final data = _parse(id, res.data);
    _cache[key] = (DateTime.now(), data);
    return data;
  }

  /// Several charts at once, in the order given. Symbols that fail are left out.
  Future<Map<String, ChartData>> charts(List<String> ids, String range, String interval) async {
    final out = <String, ChartData>{};
    const batch = 8;
    for (var i = 0; i < ids.length; i += batch) {
      final part = ids.sublist(i, i + batch > ids.length ? ids.length : i + batch);
      final results = await Future.wait(part.map((id) async {
        try {
          return await chart(id, range, interval);
        } catch (_) {
          return null;
        }
      }));
      for (var j = 0; j < part.length; j++) {
        final r = results[j];
        if (r != null) out[StockSymbols.normalise(part[j])] = r;
      }
    }
    return out;
  }

  Future<List<YahooSearchHit>> search(String query) async {
    try {
      final res = await _dio.get('/v1/finance/search',
          queryParameters: {'q': query, 'quotesCount': 15, 'newsCount': 0});
      final quotes = (res.data is Map ? res.data['quotes'] : null) as List? ?? [];
      final hits = <YahooSearchHit>[];
      for (final q in quotes.whereType<Map>()) {
        if (!_indianExchanges.contains(q['exchange']) || !_listedTypes.contains(q['quoteType'])) continue;
        final symbol = '${q['symbol'] ?? ''}';
        final name = _text(q['longname']) ?? _text(q['shortname']) ?? symbol;
        hits.add(YahooSearchHit(symbol, StockSymbols.ticker(symbol), name, StockSymbols.exchange(symbol)));
      }
      return hits;
    } on DioException catch (e) {
      throw ApiException(e.response == null
          ? 'No internet connection. Check your network and try again.'
          : 'Stock search failed. Try again shortly.');
    }
  }

  ChartData _parse(String id, dynamic body) {
    final result = body is Map ? (body['chart']?['result'] as List?) : null;
    if (result == null || result.isEmpty) throw ApiException('No market data for ${StockSymbols.ticker(id)}');
    final r = result.first as Map;
    final meta = (r['meta'] as Map?) ?? {};
    final ts = (r['timestamp'] as List?) ?? [];
    final quote = (((r['indicators'] as Map?)?['quote'] as List?)?.firstOrNull as Map?) ?? {};
    List<dynamic> col(String k) => (quote[k] as List?) ?? const [];
    final opens = col('open'), highs = col('high'), lows = col('low'), closes = col('close'), vols = col('volume');

    final candles = <Candle>[];
    for (var i = 0; i < ts.length; i++) {
      final close = i < closes.length ? closes[i] : null;
      if (close is! num) continue; // Yahoo pads gaps with nulls
      final c = round2(close.toDouble());
      double pick(List<dynamic> l) => i < l.length && l[i] is num ? round2((l[i] as num).toDouble()) : c;
      candles.add(Candle(
        time: DateTime.fromMillisecondsSinceEpoch((ts[i] as num).toInt() * 1000),
        open: pick(opens),
        high: pick(highs),
        low: pick(lows),
        close: c,
        volume: i < vols.length && vols[i] is num ? (vols[i] as num).toInt() : 0,
      ));
    }

    double? dec(dynamic v) => v is num ? round2(v.toDouble()) : null;
    final price = dec(meta['regularMarketPrice']) ?? (candles.isNotEmpty ? candles.last.close : null);
    if (price == null) throw ApiException('No price for ${StockSymbols.ticker(id)}');
    // The last daily candle is the latest session, so the one before it is the previous close.
    final previousClose = candles.length >= 2
        ? candles[candles.length - 2].close
        : dec(meta['previousClose']) ?? dec(meta['chartPreviousClose']);
    final symbol = _text(meta['symbol']) ?? id;

    return ChartData(
      stockId: symbol,
      name: _text(meta['longName']) ?? _text(meta['shortName']) ?? StockSymbols.ticker(symbol),
      exchange: StockSymbols.exchange(symbol),
      price: price,
      previousClose: previousClose,
      dayHigh: dec(meta['regularMarketDayHigh']),
      dayLow: dec(meta['regularMarketDayLow']),
      volume: meta['regularMarketVolume'] is num ? (meta['regularMarketVolume'] as num).toInt() : null,
      week52High: dec(meta['fiftyTwoWeekHigh']),
      week52Low: dec(meta['fiftyTwoWeekLow']),
      candles: candles,
    );
  }

  static String? _text(dynamic v) => v is String && v.trim().isNotEmpty ? v : null;
}
