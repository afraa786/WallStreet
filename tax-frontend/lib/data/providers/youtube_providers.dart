import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/youtube_video_model.dart';
import '../repositories/youtube_repository.dart';
import '../../services/youtube_key_provider.dart';

// Queries per category chip
const Map<String, String> learnTopics = {
  'All':        'stock market investing explained india',
  'Beginner':   'how to start investing in stocks india beginner',
  'Tax':        'capital gains tax on shares india stcg ltcg 112a',
  'Technical':  'technical analysis rsi macd moving average nse stocks',
  'Fundamental':'fundamental analysis indian stocks pe ratio balance sheet',
  'Mutual Funds':'mutual funds sip index fund india explained',
  'IPO':        'how to apply ipo india nse bse',
  'F&O':        'futures and options basics india nse risk',
};

final youtubeRepoProvider = Provider((_) => YoutubeRepository());

// Selected topic chip
final selectedLearnTopicProvider = StateProvider<String>((ref) => 'All');

// Set by the stock screen so Learn shows videos about that company
final learnStockContextProvider = StateProvider<String?>((ref) => null);

final youtubeVideosProvider =
    FutureProvider.autoDispose<List<YoutubeVideoModel>>((ref) async {
  final apiKey = ref.watch(youtubeApiKeyProvider);
  if (apiKey.isEmpty) return [];

  final stockCtx = ref.watch(learnStockContextProvider);
  final topic = ref.watch(selectedLearnTopicProvider);

  // With a stock in context and topic All, search for that company
  final query = (stockCtx != null && topic == 'All')
      ? '$stockCtx share analysis'
      : learnTopics[topic] ?? learnTopics['All']!;

  return ref.watch(youtubeRepoProvider).fetchVideos(
        query: query,
        apiKey: apiKey,
      );
});
