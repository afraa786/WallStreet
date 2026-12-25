import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/trade_model.dart';
import '../repositories/trade_repository.dart';
import '../../services/api_client.dart';

final tradeRepositoryProvider = Provider<TradeRepository>(
  (ref) => TradeRepository(ref.watch(apiClientProvider)),
);

// Current FY filter — null = all
final selectedFyProvider = StateProvider<String?>((ref) => _currentFy());

final tradesProvider = FutureProvider.autoDispose<List<TradeModel>>((ref) {
  final fy = ref.watch(selectedFyProvider);
  return ref.watch(tradeRepositoryProvider).fetchTrades(fy: fy);
});

String _currentFy() {
  final now = DateTime.now();
  final y = now.year;
  final m = now.month;
  if (m >= 4) return '$y-${((y + 1) % 100).toString().padLeft(2, '0')}';
  return '${y - 1}-${(y % 100).toString().padLeft(2, '0')}';
}
