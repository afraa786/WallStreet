import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/stock_models.dart';
import '../data/providers/providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/signal_badge.dart';
import '../widgets/ui.dart';

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  final List<SearchHit> _picked = [];
  Future<List<CompareRow>>? _rows;

  @override
  void initState() {
    super.initState();
    // Start with the watchlist, so there is something to compare straight away.
    ref.read(watchlistProvider.future).then((list) {
      if (!mounted || _picked.isNotEmpty) return;
      setState(() {
        _picked.addAll(list.take(4).map((s) =>
            SearchHit(stockId: s.stockId, symbol: s.symbol, name: s.name, exchange: s.exchange)));
        _load();
      });
    }).catchError((_) {});
  }

  void _load() {
    _rows = _picked.length < 2 ? null : ref.read(repoProvider).compare(_picked.map((h) => h.stockId).toList());
  }

  Future<void> _add() async {
    if (_picked.length >= 10) return showMessage(context, 'Compare up to 10 stocks.');
    final hit = await pickStock(context, title: 'ADD TO COMPARE');
    if (hit == null || _picked.any((h) => h.stockId == hit.stockId)) return;
    setState(() {
      _picked.add(hit);
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/')),
        title: const Text('COMPARE'),
        actions: [IconButton(icon: const Icon(Icons.add, color: kWhite), onPressed: _add)],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 60),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _picked
                  .map((h) => InputChip(
                        label: Text(h.symbol, style: const TextStyle(fontSize: 11, color: kWhite)),
                        backgroundColor: kSurface,
                        side: const BorderSide(color: kBorder),
                        deleteIconColor: kGray1,
                        onDeleted: () => setState(() {
                          _picked.remove(h);
                          _load();
                        }),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (_rows == null)
            const EmptyState(
              icon: Icons.compare_arrows,
              title: 'Pick two or more stocks.',
              body: 'Tap + to add stocks. They are ranked by momentum, with RSI, signal and risk side by side.',
            )
          else
            FutureBuilder<List<CompareRow>>(
              future: _rows,
              builder: (context, snap) {
                if (snap.hasError) return ErrorText(snap.error!);
                if (!snap.hasData) return const LoadingShimmer();
                return Column(children: snap.data!.map((r) => _CompareTile(row: r)).toList());
              },
            ),
        ],
      ),
    );
  }
}

class _CompareTile extends StatelessWidget {
  const _CompareTile({required this.row});
  final CompareRow row;

  @override
  Widget build(BuildContext context) {
    String n(double? v, [int d = 1]) => v == null ? '—' : v.toStringAsFixed(d);
    return GestureDetector(
      onTap: () => context.push('/stock/${row.stockId}'),
      child: Panel(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                TickerBox(row.symbol),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      SignalBadge(signal: row.signal),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatInr(row.price), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    ChangeText(row.changePercent),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: Metric('1 MONTH', row.change1mPercent == null ? '—' : formatChange(row.change1mPercent!),
                        color: (row.change1mPercent ?? 0) >= 0 ? kGreen : kRed)),
                Expanded(child: Metric('RSI', n(row.rsi))),
                Expanded(child: Metric('MOMENTUM', n(row.momentumScore, 2))),
                Expanded(child: Metric('RISK', '${row.riskScore}/10', alignEnd: true)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
