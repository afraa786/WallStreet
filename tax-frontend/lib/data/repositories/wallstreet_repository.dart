import '../../services/api_client.dart';
import '../../services/user_prefs.dart';
import '../models/portfolio_models.dart';
import '../models/stock_models.dart';
import '../models/tax_models.dart';

List<T> _list<T>(List<dynamic> data, T Function(Map<String, dynamic>) f) =>
    data.map((e) => f(e as Map<String, dynamic>)).toList();

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Every call the app makes to the WallStreet backend.
class WallStreetRepository {
  WallStreetRepository(this.api);
  final ApiClient api;

  // ── Market ──────────────────────────────────────────────────────────────────

  Future<List<IndexQuote>> indices() async =>
      _list(await api.get<List<dynamic>>('/market/indices'), IndexQuote.fromJson);

  Future<Movers> movers() async =>
      Movers.fromJson(await api.get<Map<String, dynamic>>('/market/movers'));

  // ── Stocks ──────────────────────────────────────────────────────────────────

  Future<List<SearchHit>> search(String q) async => _list(
      await api.get<List<dynamic>>('/stocks/search', queryParameters: {'q': q}), SearchHit.fromJson);

  Future<List<Stock>> watchlist() async =>
      _list(await api.get<List<dynamic>>('/stocks'), Stock.fromJson);

  Future<Stock> stock(String stockId) async =>
      Stock.fromJson(await api.get<Map<String, dynamic>>('/stocks/${Uri.encodeComponent(stockId)}'));

  Future<Stock> track(String stockId) async => Stock.fromJson(
      await api.post<Map<String, dynamic>>('/stocks/track', queryParameters: {'stockId': stockId}));

  Future<void> untrack(String stockId) => api.delete<void>('/stocks/${Uri.encodeComponent(stockId)}');

  Future<List<Candle>> candles(String stockId, String range) async => _list(
      await api.get<List<dynamic>>('/stocks/${Uri.encodeComponent(stockId)}/ohlc',
          queryParameters: {'range': range}),
      Candle.fromJson);

  Future<List<CompareRow>> compare(List<String> ids) async => _list(
      await api.get<List<dynamic>>('/stocks/compare', queryParameters: {'ids': ids.join(',')}),
      CompareRow.fromJson);

  // ── Portfolio ───────────────────────────────────────────────────────────────

  Future<List<Portfolio>> portfolios() async =>
      _list(await api.get<List<dynamic>>('/portfolios', headers: kUserHeader), Portfolio.fromJson);

  Future<Portfolio> createPortfolio(String name) async => Portfolio.fromJson(
      await api.post<Map<String, dynamic>>('/portfolios', data: {'name': name}, headers: kUserHeader));

  Future<void> deletePortfolio(String id) => api.delete<void>('/portfolios/$id', headers: kUserHeader);

  Future<PortfolioSummary> portfolioSummary(String id) async => PortfolioSummary.fromJson(
      await api.get<Map<String, dynamic>>('/portfolios/$id/summary', headers: kUserHeader));

  Future<List<ValuePoint>> portfolioHistory(String id, int days) async {
    final data = await api.get<Map<String, dynamic>>('/portfolios/$id/history',
        queryParameters: {'days': days}, headers: kUserHeader);
    return _list((data['history'] as List?) ?? [], ValuePoint.fromJson);
  }

  Future<void> addHolding(String portfolioId,
      {required String stockId, required int quantity, required double buyPrice, required DateTime buyDate}) =>
      api.post<Map<String, dynamic>>('/portfolios/$portfolioId/holdings',
          data: {'stockId': stockId, 'quantity': quantity, 'buyPrice': buyPrice, 'buyDate': _date(buyDate)},
          headers: kUserHeader);

  Future<void> removeHolding(String portfolioId, String holdingId) =>
      api.delete<Map<String, dynamic>>('/portfolios/$portfolioId/holdings/$holdingId', headers: kUserHeader);

  // ── Alerts ──────────────────────────────────────────────────────────────────

  Future<List<Alert>> alerts() async =>
      _list(await api.get<List<dynamic>>('/alerts', headers: kUserHeader), Alert.fromJson);

  Future<void> createAlert(
          {required String stockId, required bool above, required double target, required String email}) =>
      api.post<Map<String, dynamic>>('/alerts',
          data: {
            'stockId': stockId,
            'alertType': above ? 'PRICE_ABOVE' : 'PRICE_BELOW',
            'targetPrice': target,
            'notifyEmail': email,
          },
          headers: kUserHeader);

  Future<void> deleteAlert(String id) => api.delete<void>('/alerts/$id', headers: kUserHeader);

  // ── Trades and tax ──────────────────────────────────────────────────────────

  Future<List<Trade>> trades({String? fy}) async => _list(
      await api.get<List<dynamic>>('/trades', queryParameters: fy == null ? null : {'fy': fy}, headers: kUserHeader),
      Trade.fromJson);

  Future<void> addTrade({
    required String symbol,
    required bool buy,
    required int quantity,
    required double price,
    required DateTime date,
    String? broker,
    String? notes,
  }) =>
      api.post<Map<String, dynamic>>('/trades',
          data: {
            'symbol': symbol,
            'type': buy ? 'BUY' : 'SELL',
            'quantity': quantity,
            'pricePerUnit': price,
            'timestamp': '${_date(date)}T10:00:00',
            if (broker != null && broker.isNotEmpty) 'broker': broker,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          },
          headers: kUserHeader);

  Future<void> deleteTrade(String id) => api.delete<void>('/trades/$id', headers: kUserHeader);

  Future<TaxSummary> taxSummary(String fy) async =>
      TaxSummary.fromJson(await api.get<Map<String, dynamic>>('/tax/$kUserId/summary', queryParameters: {'fy': fy}));

  Future<SaleSimulation> simulate({required String symbol, required int quantity, required double sellPrice}) async =>
      SaleSimulation.fromJson(await api.post<Map<String, dynamic>>('/tax/$kUserId/simulate',
          data: {'symbol': symbol, 'quantity': quantity, 'sellPrice': sellPrice}));

  String taxReportUrl(String host, String fy) =>
      '${host.trim().replaceAll(RegExp(r'/+$'), '')}/api/v1/tax/$kUserId/report/pdf?fy=$fy';
}
