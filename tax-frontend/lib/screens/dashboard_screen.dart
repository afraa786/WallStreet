import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/stock_models.dart';
import '../data/providers/providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/candlestick_chart.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/signal_badge.dart';
import '../widgets/ui.dart';

const chartRanges = ['1mo', '3mo', '6mo', '1y'];
const chartRangeLabels = {'5d': '5D', '1mo': '1M', '3mo': '3M', '6mo': '6M', '1y': '1Y', '2y': '2Y', '5y': '5Y'};

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String? _chartStockId;
  String _range = '3mo';
  bool _showGainers = true;

  Future<void> _addStock() async {
    final hit = await pickStock(context, title: 'ADD TO WATCHLIST');
    if (hit == null || !mounted) return;
    try {
      await ref.read(repoProvider).track(hit.stockId);
      ref.invalidate(watchlistProvider);
      if (mounted) showMessage(context, '${hit.symbol} added to your watchlist');
    } catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final indices = ref.watch(indicesProvider);
    final movers = ref.watch(moversProvider);
    final watchlist = ref.watch(watchlistProvider);

    final stocks = watchlist.valueOrNull ?? const <Stock>[];
    final chartId = _chartStockId ?? (stocks.isNotEmpty ? stocks.first.stockId : null);

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('WALLSTREET'),
        actions: [
          IconButton(
            tooltip: 'Add stock',
            icon: const Icon(Icons.add, color: kWhite),
            onPressed: _addStock,
          ),
          IconButton(
            tooltip: 'Compare',
            icon: const Icon(Icons.compare_arrows, color: kGray1, size: 20),
            onPressed: () => context.go('/compare'),
          ),
          IconButton(
            tooltip: 'Alerts',
            icon: const Icon(Icons.notifications_none, color: kGray1, size: 20),
            onPressed: () => context.go('/alerts'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, color: kGray1, size: 20),
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: kWhite,
        backgroundColor: kCard,
        onRefresh: () async {
          ref.invalidate(indicesProvider);
          ref.invalidate(moversProvider);
          ref.invalidate(watchlistProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            // ── Indices ────────────────────────────────────────────────────
            indices.when(
              data: (list) => _IndexStrip(indices: list),
              loading: () => const SizedBox(height: 74, child: LoadingShimmer(itemCount: 1)),
              error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(indicesProvider)),
            ),

            // ── Chart ──────────────────────────────────────────────────────
            if (chartId != null) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(tickerOf(chartId),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
                    const Spacer(),
                    ChoiceRow(
                      options: chartRanges,
                      labels: chartRangeLabels,
                      selected: _range,
                      onSelect: (r) => setState(() => _range = r),
                    ),
                  ],
                ),
              ),
              if (stocks.length > 1)
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    children: stocks
                        .map((s) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceRow(
                                options: [s.stockId],
                                labels: {s.stockId: s.symbol},
                                selected: chartId,
                                onSelect: (id) => setState(() => _chartStockId = id),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ref.watch(candlesProvider('$chartId|$_range')).when(
                      loading: () => const SizedBox(height: 244, child: LoadingShimmer(itemCount: 1)),
                      error: (e, _) => SizedBox(height: 80, child: Center(child: ErrorText(e))),
                      data: (candles) => CandlestickChart(candles: candles, height: 220),
                    ),
              ),
            ],

            const SizedBox(height: 24),

            // ── Movers ─────────────────────────────────────────────────────
            SectionLabel(
              'NIFTY 50 MOVERS',
              trailing: ChoiceRow(
                options: const ['gainers', 'losers'],
                labels: const {'gainers': 'GAINERS', 'losers': 'LOSERS'},
                selected: _showGainers ? 'gainers' : 'losers',
                onSelect: (v) => setState(() => _showGainers = v == 'gainers'),
              ),
            ),
            movers.when(
              data: (m) => _MoversRow(movers: _showGainers ? m.gainers : m.losers),
              loading: () => const SizedBox(height: 84, child: LoadingShimmer(itemCount: 1)),
              error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(moversProvider)),
            ),

            const SizedBox(height: 24),

            // ── Watchlist ──────────────────────────────────────────────────
            const SectionLabel('WATCHLIST'),
            watchlist.when(
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.playlist_add,
                      title: 'Your watchlist is empty.',
                      body: 'Tap + to add NSE or BSE stocks. Prices refresh every 5 minutes while the market is open.',
                    )
                  : Column(
                      children: list
                          .map((s) => _WatchlistTile(stock: s, onTap: () => context.push('/stock/${s.stockId}')))
                          .toList(),
                    ),
              loading: () => const LoadingShimmer(),
              error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(watchlistProvider)),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexStrip extends StatelessWidget {
  const _IndexStrip({required this.indices});
  final List<IndexQuote> indices;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kSurface,
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: indices.length,
        separatorBuilder: (_, __) => const SizedBox(width: 22),
        itemBuilder: (_, i) {
          final x = indices[i];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(x.name, style: const TextStyle(color: kGray2, fontSize: 10, letterSpacing: 1)),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(formatNumber(x.value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 6),
                  ChangeText(x.changePercent, size: 10),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MoversRow extends StatelessWidget {
  const _MoversRow({required this.movers});
  final List<Mover> movers;

  @override
  Widget build(BuildContext context) {
    if (movers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('No movers yet today.', style: TextStyle(color: kGray2, fontSize: 12)),
      );
    }
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: movers.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final m = movers[i];
          return GestureDetector(
            onTap: () => context.push('/stock/${m.stockId}'),
            child: Container(
              width: 128,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(m.symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(formatInr(m.price), style: const TextStyle(fontSize: 11, color: kGray1)),
                  const SizedBox(height: 2),
                  ChangeText(m.changePercent, size: 11),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WatchlistTile extends StatelessWidget {
  const _WatchlistTile({required this.stock, required this.onTap});
  final Stock stock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final q = stock.quote;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kBorder),
        ),
        child: Row(
          children: [
            TickerBox(stock.symbol),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stock.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text('${stock.symbol} · ${stock.exchange}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10, color: kGray2)),
                      ),
                      if (stock.signal != null) ...[
                        const SizedBox(width: 8),
                        SignalBadge(signal: stock.signal!.signal),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(q != null ? formatInr(q.price) : '—', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                if (q != null) ChangeText(q.changePercent),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
