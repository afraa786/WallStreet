import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/stock_models.dart';
import '../data/providers/providers.dart';
import '../data/providers/youtube_providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/candlestick_chart.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/risk_score_bar.dart';
import '../widgets/signal_badge.dart';
import '../widgets/ui.dart';
import 'alerts_screen.dart';
import 'portfolio_screen.dart';

class StockDetailScreen extends ConsumerStatefulWidget {
  const StockDetailScreen({super.key, required this.stockId});
  final String stockId;

  @override
  ConsumerState<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends ConsumerState<StockDetailScreen> {
  String _range = '6mo';
  bool _busy = false;

  Future<void> _toggleWatch(Stock s) async {
    setState(() => _busy = true);
    try {
      final repo = ref.read(repoProvider);
      if (s.tracked) {
        await repo.untrack(s.stockId);
      } else {
        await repo.track(s.stockId);
      }
      ref.invalidate(stockProvider(widget.stockId));
      ref.invalidate(watchlistProvider);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = ref.watch(stockProvider(widget.stockId));

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Text(tickerOf(widget.stockId)),
        actions: [
          if (stock.hasValue)
            IconButton(
              tooltip: stock.value!.tracked ? 'Remove from watchlist' : 'Add to watchlist',
              icon: Icon(stock.value!.tracked ? Icons.star : Icons.star_border, color: kWhite),
              onPressed: _busy ? null : () => _toggleWatch(stock.value!),
            ),
        ],
      ),
      body: stock.when(
        loading: () => const LoadingShimmer(),
        error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(stockProvider(widget.stockId))),
        data: (s) => RefreshIndicator(
          color: kWhite,
          backgroundColor: kCard,
          onRefresh: () async {
            ref.invalidate(stockProvider(widget.stockId));
            ref.invalidate(candlesProvider('${widget.stockId}|$_range'));
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 60),
            children: [
              _Header(stock: s),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: ChoiceRow(
                  options: const ['1mo', '3mo', '6mo', '1y', '5y'],
                  labels: const {'1mo': '1M', '3mo': '3M', '6mo': '6M', '1y': '1Y', '5y': '5Y'},
                  selected: _range,
                  onSelect: (r) => setState(() => _range = r),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ref.watch(candlesProvider('${s.stockId}|$_range')).when(
                      loading: () => const SizedBox(height: 244, child: LoadingShimmer(itemCount: 1)),
                      error: (e, _) => ErrorText(e),
                      data: (c) => CandlestickChart(candles: c, height: 220),
                    ),
              ),
              const SizedBox(height: 20),
              if (s.quote != null) _Stats(q: s.quote!),
              const SizedBox(height: 20),
              if (s.signal != null) _SignalPanel(signal: s.signal!),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: _outlined,
                        icon: const Icon(Icons.notifications_none, size: 16),
                        label: const Text('ALERT'),
                        onPressed: () => showCreateAlertSheet(context, ref,
                            stockId: s.stockId, symbol: s.symbol, currentPrice: s.quote?.price),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: _outlined,
                        icon: const Icon(Icons.add_chart, size: 16),
                        label: const Text('HOLDING'),
                        onPressed: () => showAddHoldingSheet(context, ref,
                            stockId: s.stockId, symbol: s.symbol, price: s.quote?.price),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: _outlined,
                        icon: const Icon(Icons.play_circle_outline, size: 16),
                        label: const Text('LEARN'),
                        onPressed: () {
                          ref.read(learnStockContextProvider.notifier).state = s.name;
                          ref.read(selectedLearnTopicProvider.notifier).state = 'All';
                          context.go('/learn');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final _outlined = OutlinedButton.styleFrom(
  foregroundColor: kWhite,
  side: const BorderSide(color: kBorder),
  padding: const EdgeInsets.symmetric(vertical: 12),
  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
);

class _Header extends StatelessWidget {
  const _Header({required this.stock});
  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final q = stock.quote;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stock.name, style: const TextStyle(color: kGray1, fontSize: 12)),
          const SizedBox(height: 2),
          Text('${stock.exchange} · ${stock.stockId}', style: const TextStyle(color: kGray2, fontSize: 10)),
          const SizedBox(height: 10),
          if (q != null)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 10,
              children: [
                Text(formatInr(q.price), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text('${formatInrSigned(q.change)}  ${formatChange(q.changePercent)}',
                      style: TextStyle(
                          color: q.changePercent >= 0 ? kGreen : kRed, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.q});
  final PriceSnapshot q;

  @override
  Widget build(BuildContext context) {
    String inr(double? v) => v == null ? '—' : formatInr(v);
    String pct(double? v) => v == null ? '—' : formatChange(v);
    final items = [
      ('PREV CLOSE', inr(q.previousClose), kWhite),
      ('DAY HIGH', inr(q.dayHigh), kWhite),
      ('DAY LOW', inr(q.dayLow), kWhite),
      ('VOLUME', q.volume == null ? '—' : formatVolume(q.volume!), kWhite),
      ('52W HIGH', inr(q.week52High), kWhite),
      ('52W LOW', inr(q.week52Low), kWhite),
      ('1 WEEK', pct(q.change1wPercent), (q.change1wPercent ?? 0) >= 0 ? kGreen : kRed),
      ('1 MONTH', pct(q.change1mPercent), (q.change1mPercent ?? 0) >= 0 ? kGreen : kRed),
    ];
    return Panel(
      child: LayoutBuilder(builder: (context, c) {
        final w = (c.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 14,
          children: items.map((i) => SizedBox(width: w, child: Metric(i.$1, i.$2, color: i.$3))).toList(),
        );
      }),
    );
  }
}

class _SignalPanel extends StatelessWidget {
  const _SignalPanel({required this.signal});
  final StockSignal signal;

  @override
  Widget build(BuildContext context) {
    String n(double? v, [int d = 2]) => v == null ? '—' : formatNumber(v, decimals: d);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('TECHNICAL SIGNAL',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2, color: kGray1)),
              ),
              SignalBadge(signal: signal.signal, strength: signal.strength),
            ],
          ),
          const SizedBox(height: 12),
          Text(signal.explanation, style: const TextStyle(fontSize: 12, height: 1.6, color: kWhite)),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 24) / 3;
            return Wrap(spacing: 12, runSpacing: 12, children: [
              SizedBox(width: w, child: Metric('RSI 14', n(signal.rsi, 1))),
              SizedBox(width: w, child: Metric('MACD', n(signal.macd))),
              SizedBox(width: w, child: Metric('SIGNAL', n(signal.macdSignal))),
              SizedBox(width: w, child: Metric('SMA 7', n(signal.sma7))),
              SizedBox(width: w, child: Metric('SMA 30', n(signal.sma30))),
              SizedBox(width: w, child: Metric('BOLL UP', n(signal.bollingerUpper))),
            ]);
          }),
          const SizedBox(height: 16),
          const Text('RISK', style: TextStyle(color: kGray2, fontSize: 9, letterSpacing: 1)),
          const SizedBox(height: 6),
          RiskScoreBar(score: signal.riskScore),
          const SizedBox(height: 12),
          const Text('Signals come from price history only. They are not investment advice.',
              style: TextStyle(color: kGray2, fontSize: 10)),
        ],
      ),
    );
  }
}
