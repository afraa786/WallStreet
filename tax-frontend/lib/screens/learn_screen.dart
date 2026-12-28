import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers/youtube_providers.dart';
import '../data/models/youtube_video_model.dart';
import '../services/open_url.dart';
import '../utils/theme.dart';
import '../widgets/loading_shimmer.dart';

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fromLibrary = ref.watch(learnUsesLibraryProvider);
    final stockCtx = ref.watch(learnStockContextProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('LEARN'),
            if (stockCtx != null && !fromLibrary)
              Text('Videos about $stockCtx',
                  style: const TextStyle(fontSize: 12, color: Colors.white54)),
          ],
        ),
        actions: [
          if (stockCtx != null && !fromLibrary)
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              tooltip: 'Clear stock filter',
              onPressed: () =>
                  ref.read(learnStockContextProvider.notifier).state = null,
            ),
        ],
      ),
      body: const _VideoContent(),
    );
  }
}

// ── Main video content ────────────────────────────────────────────────────────

class _VideoContent extends ConsumerWidget {
  const _VideoContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTopic = ref.watch(selectedLearnTopicProvider);
    final videos = ref.watch(youtubeVideosProvider);
    final fromLibrary = ref.watch(learnUsesLibraryProvider);

    return Column(
      children: [
        // Topic chips
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: learnTopics.keys.map((topic) {
              final selected = topic == selectedTopic;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(topic),
                  selected: selected,
                  onSelected: (_) {
                    ref.read(selectedLearnTopicProvider.notifier).state = topic;
                    // Picking a topic clears the stock filter
                    if (topic != 'All') {
                      ref.read(learnStockContextProvider.notifier).state = null;
                    }
                  },
                  selectedColor: kWhite,
                  labelStyle: TextStyle(
                    color: selected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  backgroundColor: kCard,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                  side: BorderSide(
                      color: selected
                          ? kWhite
                          : kBorder),
                ),
              );
            }).toList(),
          ),
        ),

        if (fromLibrary)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              'Picked videos from Indian finance channels. Add a YouTube API key in Settings to search any topic.',
              style: TextStyle(color: kGray2, fontSize: 11),
            ),
          ),

        // Video grid
        Expanded(
          child: videos.when(
            loading: () => const LoadingShimmer(),
            error: (e, _) => Center(
                child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline,
                    color: Colors.redAccent, size: 40),
                const SizedBox(height: 12),
                Text(e.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60)),
                const SizedBox(height: 16),
                const Text(
                    'Check your YouTube API key in Settings.\n'
                    'Make sure YouTube Data API v3 is enabled.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
              ]),
            )),
            data: (list) {
              if (list.isEmpty) {
                return const Center(
                    child: Text('No videos found.',
                        style: TextStyle(color: Colors.white54)));
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  // Fixed height: 110 thumbnail + two title lines + channel, so it fits on 320 dp phones too.
                  mainAxisExtent: 200,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: list.length,
                itemBuilder: (context, i) => _VideoCard(video: list[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Video card ────────────────────────────────────────────────────────────────

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video});
  final YoutubeVideoModel video;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openUrl(video.youtubeUrl),
      child: Container(
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(6)),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  video.thumbnailUrl.isNotEmpty
                      ? Image.network(
                          video.thumbnailUrl,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 110,
                            color: kSurface,
                            child: const Icon(Icons.video_library,
                                color: Colors.white24, size: 36),
                          ),
                        )
                      : Container(
                          height: 110,
                          color: kSurface,
                          child: const Icon(Icons.video_library,
                              color: Colors.white24, size: 36),
                        ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.red.withAlpha(230),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.play_arrow,
                        color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),

            // Title + channel
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    video.channelName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: kGray1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
