import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:alpharedge_flutter/data/models/stock_models.dart';
import 'package:alpharedge_flutter/data/providers/providers.dart';
import 'package:alpharedge_flutter/data/providers/youtube_providers.dart';
import 'package:alpharedge_flutter/main.dart';
import 'package:alpharedge_flutter/utils/formatters.dart';

void main() {
  testWidgets('Markets screen shows indices and the watchlist', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indicesProvider.overrideWith((_) async => [
                IndexQuote(symbol: '^NSEI', name: 'NIFTY 50', value: 25296.65, change: 16.25, changePercent: 0.06),
              ]),
          moversProvider.overrideWith((_) async => Movers(gainers: [], losers: [])),
          watchlistProvider.overrideWith((_) async => []),
        ],
        child: const WallStreetApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('WALLSTREET'), findsOneWidget);
    expect(find.text('NIFTY 50'), findsOneWidget);
    expect(find.text('25,296.65'), findsOneWidget);
    expect(find.text('Your watchlist is empty.'), findsOneWidget);
  });

  test('financial year runs April to March', () {
    expect(financialYearOf(DateTime(2026, 3, 31)), '2025-26');
    expect(financialYearOf(DateTime(2026, 4, 1)), '2026-27');
  });

  test('rupees use Indian grouping', () {
    expect(formatInr(125000), '₹1,25,000.00');
    expect(formatInrSigned(-1800), '-₹1,800.00');
    expect(tickerOf('RELIANCE.NS'), 'RELIANCE');
    expect(formatVolume(5363459), '53.6L');
  });

  test('Learn works without a YouTube key', () {
    expect(libraryVideos('Tax'), hasLength(6));
    expect(libraryVideos('All'), hasLength(14));
    expect(libraryVideos('Tax').first.thumbnailUrl, startsWith('https://i.ytimg.com/vi/'));
    for (final topic in learnTopics.keys) {
      expect(libraryVideos(topic), isNotEmpty, reason: topic);
    }
  });
}
