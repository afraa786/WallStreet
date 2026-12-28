import '../../services/api_client.dart';
import '../../services/open_url.dart';
import '../../services/user_prefs.dart';
import '../models/portfolio_models.dart';
import '../models/stock_models.dart';
import '../models/tax_models.dart';

List<T> _list<T>(List<dynamic> data, T Function(Map<String, dynamic>) f) =>
    data.map((e) => f(e as Map<String, dynamic>)).toList();

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Everything the screens need. [LocalRepository] does it all on the phone;
/// [RemoteRepository] talks to a WallStreet server when one is set in Settings.
abstract class WallStreetRepository {
  Future<List<IndexQuote>> indices();
  Future<Movers> movers();
  Future<List<SearchHit>> search(String q);
  Future<List<Stock>> watchlist();
  Future<Stock> stock(String stockId);
  Future<Stock> track(String stockId);
  Future<void> untrack(String stockId);
  Future<List<Candle>> candles(String stockId, String range);
  Future<List<CompareRow>> compare(List<String> ids);
  Future<List<Portfolio>> portfolios();
  Future<Portfolio> createPortfolio(String name);
  Future<void> deletePortfolio(String id);
  Future<PortfolioSummary> portfolioSummary(String id);
  Future<List<ValuePoint>> portfolioHistory(String id, int days);
  Future<void> addHolding(String portfolioId,
      {required String stockId, required int quantity, required double buyPrice, required DateTime buyDate});
  Future<void> removeHolding(String portfolioId, String holdingId);
  Future<List<Alert>> alerts();
  Future<void> createAlert({required String stockId, required bool above, required double target, required String email});
  Future<void> deleteAlert(String id);
  Future<List<Trade>> trades({String? fy});
  Future<void> addTrade({
    required String symbol,
    required bool buy,
    required int quantity,
    required double price,
    required DateTime date,
    String? broker,
    String? notes,
  });
  Future<void> deleteTrade(String id);
  Future<TaxSummary> taxSummary(String fy);
  Future<SaleSimulation> simulate({required String symbol, required int quantity, required double sellPrice});

  /// Opens or shares the capital gains PDF for [fy].
  Future<void> openTaxReport(String fy);

  /// Alerts are emailed by the server, or checked on the phone.
  bool get alertsByEmail;
}

/// Calls to a WallStreet backend server.
class RemoteRepository implements WallStreetRepository {
  RemoteRepository(this.api, this.host);
  final ApiClient api;
  final String host;

  @override
  bool get alertsByEmail => true;

  // ── Market ──────────────────────────────────────────────────────────────────

  @override
  Future<List<IndexQuote>> indices() async =>
      _list(await api.get<List<dynamic>>('/market/indices'), IndexQuote.fromJson);

  @override
  Future<Movers> movers() async =>
      Movers.fromJson(await api.get<Map<String, dynamic>>('/market/movers'));

  // ── Stocks ──────────────────────────────────────────────────────────────────

  @override
  Future<List<SearchHit>> search(String q) async => _list(
      await api.get<List<dynamic>>('/stocks/search', queryParameters: {'q': q}), SearchHit.fromJson);

  @override
  Future<List<Stock>> watchlist() async =>
      _list(await api.get<List<dynamic>>('/stocks'), Stock.fromJson);

  @override
  Future<Stock> stock(String stockId) async =>
      Stock.fromJson(await api.get<Map<String, dynamic>>('/stocks/${Uri.encodeComponent(stockId)}'));

  @override
  Future<Stock> track(String stockId) async => Stock.fromJson(
      await api.post<Map<String, dynamic>>('/stocks/track', queryParameters: {'stockId': stockId}));

  @override
  Future<void> untrack(String stockId) => api.delete<void>('/stocks/${Uri.encodeComponent(stockId)}');

  @override
  Future<List<Candle>> candles(String stockId, String range) async => _list(
      await api.get<List<dynamic>>('/stocks/${Uri.encodeComponent(stockId)}/ohlc',
          queryParameters: {'range': range}),
      Candle.fromJson);

  @override
  Future<List<CompareRow>> compare(List<String> ids) async => _list(
      await api.get<List<dynamic>>('/stocks/compare', queryParameters: {'ids': ids.join(',')}),
      CompareRow.fromJson);

  // ── Portfolio ───────────────────────────────────────────────────────────────

  @override
  Future<List<Portfolio>> portfolios() async =>
      _list(await api.get<List<dynamic>>('/portfolios', headers: kUserHeader), Portfolio.fromJson);

  @override
  Future<Portfolio> createPortfolio(String name) async => Portfolio.fromJson(
      await api.post<Map<String, dynamic>>('/portfolios', data: {'name': name}, headers: kUserHeader));

  @override
  Future<void> deletePortfolio(String id) => api.delete<void>('/portfolios/$id', headers: kUserHeader);

  @override
  Future<PortfolioSummary> portfolioSummary(String id) async => PortfolioSummary.fromJson(
      await api.get<Map<String, dynamic>>('/portfolios/$id/summary', headers: kUserHeader));

  @override
  Future<List<ValuePoint>> portfolioHistory(String id, int days) async {
    final data = await api.get<Map<String, dynamic>>('/portfolios/$id/history',
        queryParameters: {'days': days}, headers: kUserHeader);
    return _list((data['history'] as List?) ?? [], ValuePoint.fromJson);
  }

  @override
  Future<void> addHolding(String portfolioId,
      {required String stockId, required int quantity, required double buyPrice, required DateTime buyDate}) =>
      api.post<Map<String, dynamic>>('/portfolios/$portfolioId/holdings',
          data: {'stockId': stockId, 'quantity': quantity, 'buyPrice': buyPrice, 'buyDate': _date(buyDate)},
          headers: kUserHeader);

  @override
  Future<void> removeHolding(String portfolioId, String holdingId) =>
      api.delete<Map<String, dynamic>>('/portfolios/$portfolioId/holdings/$holdingId', headers: kUserHeader);

  // ── Alerts ──────────────────────────────────────────────────────────────────

  @override
  Future<List<Alert>> alerts() async =>
      _list(await api.get<List<dynamic>>('/alerts', headers: kUserHeader), Alert.fromJson);

  @override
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

  @override
  Future<void> deleteAlert(String id) => api.delete<void>('/alerts/$id', headers: kUserHeader);

  // ── Trades and tax ──────────────────────────────────────────────────────────

  @override
  Future<List<Trade>> trades({String? fy}) async => _list(
      await api.get<List<dynamic>>('/trades', queryParameters: fy == null ? null : {'fy': fy}, headers: kUserHeader),
      Trade.fromJson);

  @override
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

  @override
  Future<void> deleteTrade(String id) => api.delete<void>('/trades/$id', headers: kUserHeader);

  @override
  Future<TaxSummary> taxSummary(String fy) async =>
      TaxSummary.fromJson(await api.get<Map<String, dynamic>>('/tax/$kUserId/summary', queryParameters: {'fy': fy}));

  @override
  Future<SaleSimulation> simulate({required String symbol, required int quantity, required double sellPrice}) async =>
      SaleSimulation.fromJson(await api.post<Map<String, dynamic>>('/tax/$kUserId/simulate',
          data: {'symbol': symbol, 'quantity': quantity, 'sellPrice': sellPrice}));

  @override
  Future<void> openTaxReport(String fy) =>
      openUrl('${host.trim().replaceAll(RegExp(r'/+$'), '')}/api/v1/tax/$kUserId/report/pdf?fy=$fy');
}
