import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../learn_library.dart';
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

/// True when the list comes from the built-in library rather than a live YouTube search.
final learnUsesLibraryProvider = Provider<bool>((ref) => ref.watch(youtubeApiKeyProvider).isEmpty);

YoutubeVideoModel _fromLibrary(LearnVideo v) => YoutubeVideoModel(
      videoId: v.id,
      title: v.title,
      channelName: '${v.channel} · ${v.length}',
      thumbnailUrl: 'https://i.ytimg.com/vi/${v.id}/hqdefault.jpg',
      publishedAt: '',
      description: '',
    );

/// Built-in videos for a topic. "All" takes the first two from every topic.
List<YoutubeVideoModel> libraryVideos(String topic) {
  if (topic != 'All' && learnLibrary.containsKey(topic)) {
    return learnLibrary[topic]!.map(_fromLibrary).toList();
  }
  return [for (final list in learnLibrary.values) ...list.take(2)].map(_fromLibrary).toList();
}

final youtubeVideosProvider =
    FutureProvider.autoDispose<List<YoutubeVideoModel>>((ref) async {
  final apiKey = ref.watch(youtubeApiKeyProvider);
  final stockCtx = ref.watch(learnStockContextProvider);
  final topic = ref.watch(selectedLearnTopicProvider);

  // No key: the built-in library, which needs no sign-up and works for everyone.
  if (apiKey.isEmpty) return libraryVideos(topic);

  // With a key: live search, for a stock in context or the chosen topic.
  final query = (stockCtx != null && topic == 'All')
      ? '$stockCtx share analysis'
      : learnTopics[topic] ?? learnTopics['All']!;
  try {
    final live = await ref.watch(youtubeRepoProvider).fetchVideos(query: query, apiKey: apiKey);
    return live.isEmpty ? libraryVideos(topic) : live;
  } catch (_) {
    // A bad or over-quota key should not leave the screen empty.
    return libraryVideos(topic);
  }
});
