import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/api_client.dart';
import '../models/portfolio_models.dart';
import '../models/stock_models.dart';
import '../models/tax_models.dart';
import '../local/local_repository.dart';
import '../repositories/wallstreet_repository.dart';

/// On the phone unless a server address is set in Settings.
final repoProvider = Provider<WallStreetRepository>((ref) {
  final host = ref.watch(apiBaseUrlProvider).trim();
  if (host.isEmpty) return ref.watch(localRepoProvider);
  return RemoteRepository(ref.watch(apiClientProvider), host);
});

/// One instance for the app's life, so its one-minute price cache is shared by every screen.
final localRepoProvider = Provider<LocalRepository>((ref) => LocalRepository());

// ── Market ────────────────────────────────────────────────────────────────────

final indicesProvider = FutureProvider.autoDispose<List<IndexQuote>>(
  (ref) => ref.watch(repoProvider).indices(),
);

final moversProvider = FutureProvider.autoDispose<Movers>(
  (ref) => ref.watch(repoProvider).movers(),
);

// ── Stocks ────────────────────────────────────────────────────────────────────

final watchlistProvider = FutureProvider.autoDispose<List<Stock>>(
  (ref) => ref.watch(repoProvider).watchlist(),
);

final stockProvider = FutureProvider.autoDispose.family<Stock, String>(
  (ref, stockId) => ref.watch(repoProvider).stock(stockId),
);

/// Key is "stockId|range", for example "INFY.NS|3mo".
final candlesProvider = FutureProvider.autoDispose.family<List<Candle>, String>((ref, key) {
  final i = key.lastIndexOf('|');
  return ref.watch(repoProvider).candles(key.substring(0, i), key.substring(i + 1));
});

final searchProvider = FutureProvider.autoDispose.family<List<SearchHit>, String>((ref, q) async {
  if (q.trim().length < 2) return [];
  await Future<void>.delayed(const Duration(milliseconds: 300)); // debounce typing
  return ref.watch(repoProvider).search(q.trim());
});

// ── Portfolio ─────────────────────────────────────────────────────────────────

final portfoliosProvider = FutureProvider.autoDispose<List<Portfolio>>(
  (ref) => ref.watch(repoProvider).portfolios(),
);

final selectedPortfolioProvider = StateProvider<String?>((ref) => null);

final portfolioSummaryProvider = FutureProvider.autoDispose.family<PortfolioSummary, String>(
  (ref, id) => ref.watch(repoProvider).portfolioSummary(id),
);

final portfolioHistoryProvider = FutureProvider.autoDispose.family<List<ValuePoint>, String>(
  (ref, id) => ref.watch(repoProvider).portfolioHistory(id, 30),
);

// ── Alerts ────────────────────────────────────────────────────────────────────

final alertsProvider = FutureProvider.autoDispose<List<Alert>>(
  (ref) => ref.watch(repoProvider).alerts(),
);

// ── Trades and tax ────────────────────────────────────────────────────────────

/// Indian financial year (April to March) containing [d], as "2025-26".
String financialYearOf(DateTime d) {
  final start = d.month >= 4 ? d.year : d.year - 1;
  return '$start-${((start + 1) % 100).toString().padLeft(2, '0')}';
}

/// The current financial year and the three before it.
List<String> recentFinancialYears() {
  final now = DateTime.now();
  return List.generate(4, (i) => financialYearOf(DateTime(now.year - i, now.month, 1)));
}

final selectedFyProvider = StateProvider<String>((ref) => financialYearOf(DateTime.now()));

final tradesProvider = FutureProvider.autoDispose<List<Trade>>(
  (ref) => ref.watch(repoProvider).trades(fy: ref.watch(selectedFyProvider)),
);

final allTradesProvider = FutureProvider.autoDispose<List<Trade>>(
  (ref) => ref.watch(repoProvider).trades(),
);

final taxSummaryProvider = FutureProvider.autoDispose<TaxSummary>(
  (ref) => ref.watch(repoProvider).taxSummary(ref.watch(selectedFyProvider)),
);
