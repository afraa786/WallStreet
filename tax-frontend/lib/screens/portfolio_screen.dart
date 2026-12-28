import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/portfolio_models.dart';
import '../data/providers/providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/ui.dart';

/// Sheet to add shares to a portfolio. Leave [stockId] null to pick a stock first.
Future<void> showAddHoldingSheet(BuildContext context, WidgetRef ref,
    {String? stockId, String? symbol, double? price}) async {
  var id = stockId;
  var sym = symbol;
  if (id == null) {
    final hit = await pickStock(context, title: 'ADD HOLDING');
    if (hit == null || !context.mounted) return;
    id = hit.stockId;
    sym = hit.symbol;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (_) => _HoldingSheet(stockId: id!, symbol: sym ?? tickerOf(id), price: price),
  );
}

class _HoldingSheet extends ConsumerStatefulWidget {
  const _HoldingSheet({required this.stockId, required this.symbol, this.price});
  final String stockId;
  final String symbol;
  final double? price;

  @override
  ConsumerState<_HoldingSheet> createState() => _HoldingSheetState();
}

class _HoldingSheetState extends ConsumerState<_HoldingSheet> {
  final _qty = TextEditingController();
  late final _price = TextEditingController(text: widget.price?.toStringAsFixed(2) ?? '');
  DateTime _date = DateTime.now();
  String? _portfolioId;
  bool _saving = false;

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save(List<Portfolio> portfolios) async {
    final qty = int.tryParse(_qty.text.trim());
    final price = double.tryParse(_price.text.trim());
    if (qty == null || qty < 1) return showMessage(context, 'Enter a whole number of shares.');
    if (price == null || price <= 0) return showMessage(context, 'Enter the price you paid.');
    setState(() => _saving = true);
    try {
      final repo = ref.read(repoProvider);
      var pid = _portfolioId ?? ref.read(selectedPortfolioProvider) ?? (portfolios.isNotEmpty ? portfolios.first.id : null);
      pid ??= (await repo.createPortfolio('My portfolio')).id;
      await repo.addHolding(pid, stockId: widget.stockId, quantity: qty, buyPrice: price, buyDate: _date);
      ref.read(selectedPortfolioProvider.notifier).state = pid;
      ref.invalidate(portfoliosProvider);
      ref.invalidate(portfolioSummaryProvider(pid));
      ref.invalidate(portfolioHistoryProvider(pid));
      if (mounted) {
        Navigator.of(context).pop();
        showMessage(context, '$qty ${widget.symbol} added');
      }
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final portfolios = ref.watch(portfoliosProvider).valueOrNull ?? const <Portfolio>[];
    final selected = _portfolioId ?? ref.watch(selectedPortfolioProvider) ?? (portfolios.isNotEmpty ? portfolios.first.id : null);
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('ADD HOLDING · ${widget.symbol}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 2)),
            const SizedBox(height: 16),
            if (portfolios.length > 1) ...[
              ChoiceRow(
                options: portfolios.map((p) => p.id).toList(),
                labels: {for (final p in portfolios) p.id: p.name.toUpperCase()},
                selected: selected ?? '',
                onSelect: (v) => setState(() => _portfolioId = v),
              ),
              const SizedBox(height: 14),
            ],
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _qty,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: fieldDecoration('SHARES', hint: '10'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: fieldDecoration('BUY PRICE', prefix: '₹ '),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DateField(date: _date, label: 'BOUGHT ON', onPick: (d) => setState(() => _date = d)),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: _saving ? null : () => _save(portfolios), child: const Text('ADD')),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.label, required this.onPick});
  final DateTime date;
  final String label;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final d = await pickDate(context, date);
        if (d != null) onPick(d);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kBorder),
        ),
        child: Row(children: [
          const Icon(Icons.calendar_today_outlined, size: 16, color: kGray1),
          const SizedBox(width: 10),
          Text('$label  ', style: const TextStyle(color: kGray2, fontSize: 11, letterSpacing: 1)),
          Text(formatDate(date), style: const TextStyle(color: kWhite, fontSize: 13)),
        ]),
      ),
    );
  }
}

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  Future<void> _newPortfolio(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('NEW PORTFOLIO', style: TextStyle(fontSize: 13, letterSpacing: 2)),
        content: TextField(controller: ctrl, autofocus: true, decoration: fieldDecoration('NAME', hint: 'Long term')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL', style: TextStyle(color: kGray1))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('CREATE', style: TextStyle(color: kWhite))),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    try {
      final p = await ref.read(repoProvider).createPortfolio(name);
      ref.read(selectedPortfolioProvider.notifier).state = p.id;
      ref.invalidate(portfoliosProvider);
    } catch (e) {
      if (context.mounted) showMessage(context, e);
    }
  }

  Future<void> _deletePortfolio(BuildContext context, WidgetRef ref, Portfolio p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: Text('Delete ${p.name}?', style: const TextStyle(fontSize: 14)),
        content: const Text('Its holdings are removed too. Your logged trades are not affected.',
            style: TextStyle(color: kGray1, fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL', style: TextStyle(color: kGray1))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('DELETE', style: TextStyle(color: kRed))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repoProvider).deletePortfolio(p.id);
      ref.read(selectedPortfolioProvider.notifier).state = null;
      ref.invalidate(portfoliosProvider);
    } catch (e) {
      if (context.mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolios = ref.watch(portfoliosProvider);
    final list = portfolios.valueOrNull ?? const <Portfolio>[];
    final selectedId = ref.watch(selectedPortfolioProvider);
    final current = list.where((p) => p.id == selectedId).firstOrNull ?? list.firstOrNull;

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('PORTFOLIO'),
        actions: [
          IconButton(
            tooltip: 'New portfolio',
            icon: const Icon(Icons.create_new_folder_outlined, color: kGray1, size: 20),
            onPressed: () => _newPortfolio(context, ref),
          ),
          if (current != null)
            IconButton(
              tooltip: 'Delete portfolio',
              icon: const Icon(Icons.delete_outline, color: kGray1, size: 20),
              onPressed: () => _deletePortfolio(context, ref, current),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kWhite,
        foregroundColor: kBg,
        onPressed: () => showAddHoldingSheet(context, ref),
        child: const Icon(Icons.add),
      ),
      body: portfolios.when(
        loading: () => const LoadingShimmer(),
        error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(portfoliosProvider)),
        data: (_) {
          if (current == null) {
            return const Center(
              child: EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: 'No holdings yet.',
                body: 'Tap + to add the shares you own. You will see their value, profit and loss, and which ones are long-term for tax.',
              ),
            );
          }
          return RefreshIndicator(
            color: kWhite,
            backgroundColor: kCard,
            onRefresh: () async {
              ref.invalidate(portfolioSummaryProvider(current.id));
              ref.invalidate(portfolioHistoryProvider(current.id));
            },
            child: ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 100),
              children: [
                if (list.length > 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: ChoiceRow(
                      options: list.map((p) => p.id).toList(),
                      labels: {for (final p in list) p.id: p.name.toUpperCase()},
                      selected: current.id,
                      onSelect: (id) => ref.read(selectedPortfolioProvider.notifier).state = id,
                    ),
                  ),
                _PortfolioBody(portfolioId: current.id),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PortfolioBody extends ConsumerWidget {
  const _PortfolioBody({required this.portfolioId});
  final String portfolioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(portfolioSummaryProvider(portfolioId));
    final history = ref.watch(portfolioHistoryProvider(portfolioId));

    return summary.when(
      loading: () => const LoadingShimmer(),
      error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(portfolioSummaryProvider(portfolioId))),
      data: (s) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name.toUpperCase(), style: const TextStyle(color: kGray2, fontSize: 10, letterSpacing: 2)),
                const SizedBox(height: 6),
                Text(formatInr(s.totalValue), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${formatInrSigned(s.totalPnl)}  ${formatChange(s.totalPnlPercent)} overall',
                    style: TextStyle(color: s.totalPnl >= 0 ? kGreen : kRed, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: Metric('INVESTED', formatInr0(s.totalInvested))),
                    Expanded(
                        child: Metric('TODAY', formatInrSigned(s.dayChange), color: s.dayChange >= 0 ? kGreen : kRed)),
                    Expanded(child: Metric('HOLDINGS', '${s.holdings.length}', alignEnd: true)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          history.when(
            loading: () => const SizedBox(height: 150),
            error: (_, __) => const SizedBox.shrink(),
            data: (points) => points.length < 2 ? const SizedBox.shrink() : _ValueChart(points: points),
          ),
          const SizedBox(height: 20),
          const SectionLabel('HOLDINGS'),
          if (s.holdings.isEmpty)
            const EmptyState(icon: Icons.add_chart, title: 'This portfolio is empty.', body: 'Tap + to add shares.')
          else
            ...s.holdings.map((h) => _HoldingTile(
                  holding: h,
                  onTap: () => context.push('/stock/${h.stockId}'),
                  onDelete: () async {
                    try {
                      await ref.read(repoProvider).removeHolding(portfolioId, h.holdingId);
                    } catch (e) {
                      if (context.mounted) showMessage(context, e);
                    }
                    ref.invalidate(portfolioSummaryProvider(portfolioId));
                    ref.invalidate(portfolioHistoryProvider(portfolioId));
                    ref.invalidate(portfoliosProvider);
                  },
                )),
        ],
      ),
    );
  }
}

class _ValueChart extends StatelessWidget {
  const _ValueChart({required this.points});
  final List<ValuePoint> points;

  @override
  Widget build(BuildContext context) {
    final up = points.last.value >= points.first.value;
    final color = up ? kGreen : kRed;
    final values = points.map((p) => p.value);
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final pad = (max - min) == 0 ? (max == 0 ? 1.0 : max * 0.02) : (max - min) * 0.15;
    return Panel(
      padding: const EdgeInsets.fromLTRB(8, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 8),
            child: Text('LAST 30 DAYS', style: TextStyle(color: kGray2, fontSize: 9, letterSpacing: 1)),
          ),
          SizedBox(
            height: 130,
            child: LineChart(
              LineChartData(
                minY: min - pad,
                maxY: max + pad,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => kSurface,
                    getTooltipItems: (spots) => spots
                        .map((sp) => LineTooltipItem(
                              '${formatDate(points[sp.x.toInt()].date)}\n${formatInr0(sp.y)}',
                              const TextStyle(color: kWhite, fontSize: 10),
                            ))
                        .toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value)],
                    isCurved: true,
                    color: color,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: color.withAlpha(30)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HoldingTile extends StatelessWidget {
  const _HoldingTile({required this.holding, required this.onTap, required this.onDelete});
  final HoldingPerformance holding;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final h = holding;
    final color = h.pnl >= 0 ? kGreen : kRed;
    return Dismissible(
      key: Key(h.holdingId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: kRed,
        child: const Icon(Icons.delete_outline, color: kWhite, size: 20),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onTap,
        child: Panel(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  TickerBox(h.symbol),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h.symbol, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text('${h.quantity.toStringAsFixed(0)} × ${formatInr(h.buyPrice)}',
                            style: const TextStyle(color: kGray2, fontSize: 11)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatInr(h.currentValue), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('${formatInrSigned(h.pnl)} (${formatChange(h.pnlPercent)})',
                          style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: (h.allocationPercent / 100).clamp(0, 1),
                        minHeight: 3,
                        backgroundColor: kBorder,
                        color: kGray1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${h.allocationPercent.toStringAsFixed(1)}%', style: const TextStyle(color: kGray2, fontSize: 10)),
                  const SizedBox(width: 10),
                  Text(h.longTerm ? 'LONG-TERM' : 'SHORT-TERM',
                      style: TextStyle(
                          color: h.longTerm ? kGreen : kGray1, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
