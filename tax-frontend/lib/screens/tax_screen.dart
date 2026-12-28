import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/tax_models.dart';
import '../data/providers/providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/ui.dart';

const brokers = ['Zerodha', 'Groww', 'Upstox', 'Angel One', 'ICICI Direct', 'Other'];

class TaxScreen extends ConsumerWidget {
  const TaxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fy = ref.watch(selectedFyProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          title: const Text('TAX'),
          actions: [
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: fy,
                dropdownColor: kCard,
                style: const TextStyle(color: kWhite, fontSize: 12),
                items: recentFinancialYears()
                    .map((f) => DropdownMenuItem(value: f, child: Text('FY $f')))
                    .toList(),
                onChanged: (v) => ref.read(selectedFyProvider.notifier).state = v!,
              ),
            ),
            IconButton(
              tooltip: 'Download PDF report',
              icon: const Icon(Icons.picture_as_pdf_outlined, color: kGray1, size: 20),
              onPressed: () async {
                try {
                  await ref.read(repoProvider).openTaxReport(fy);
                } catch (e) {
                  if (context.mounted) showMessage(context, e);
                }
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: kWhite,
            labelColor: kWhite,
            unselectedLabelColor: kGray2,
            labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5),
            tabs: [Tab(text: 'SUMMARY'), Tab(text: 'TRADES'), Tab(text: 'WHAT IF')],
          ),
        ),
        body: const TabBarView(children: [_SummaryTab(), _TradesTab(), _WhatIfTab()]),
      ),
    );
  }
}

// ── Summary ───────────────────────────────────────────────────────────────────

class _SummaryTab extends ConsumerWidget {
  const _SummaryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(taxSummaryProvider);
    return summary.when(
      loading: () => const LoadingShimmer(),
      error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(taxSummaryProvider)),
      data: (s) => RefreshIndicator(
        color: kWhite,
        backgroundColor: kCard,
        onRefresh: () async => ref.invalidate(taxSummaryProvider),
        child: ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 100),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TAX PAYABLE · FY ${s.financialYear}',
                      style: const TextStyle(color: kGray2, fontSize: 10, letterSpacing: 2)),
                  const SizedBox(height: 6),
                  Text(formatInr(s.totalTax),
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: s.totalTax > 0 ? kRed : kWhite)),
                  const SizedBox(height: 4),
                  Text('${s.sellCount} sells worth ${formatInr0(s.totalSellValue)}, including 4% cess',
                      style: const TextStyle(color: kGray1, fontSize: 11)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: Metric('SHORT-TERM TAX', formatInr0(s.shortTermTax))),
                    Expanded(child: Metric('LONG-TERM TAX', formatInr0(s.longTermTax))),
                    Expanded(child: Metric('CESS', formatInr0(s.cess), alignEnd: true)),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _ExemptionBar(used: s.ltcgExemptionUsed, limit: s.ltcgExemptionLimit),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                children: [
                  LineItem('Short-term gains (111A)', formatInr(s.shortTermGain), color: kGreen),
                  LineItem('Short-term losses', formatInr(s.shortTermLoss), color: kRed),
                  LineItem('Long-term gains (112A)', formatInr(s.longTermGain), color: kGreen),
                  LineItem('Long-term losses', formatInr(s.longTermLoss), color: kRed),
                  const Divider(color: kBorder),
                  LineItem('Net short-term after set-off', formatInr(s.netShortTermGain)),
                  LineItem('Net long-term after set-off', formatInr(s.netLongTermGain)),
                  LineItem('Taxable long-term', formatInr(s.taxableLongTermGain)),
                  const Divider(color: kBorder),
                  LineItem('Total tax', formatInr(s.totalTax), bold: true),
                  if (s.shortTermLossCarriedForward > 0 || s.longTermLossCarriedForward > 0) ...[
                    const Divider(color: kBorder),
                    LineItem('Short-term loss to carry forward', formatInr(s.shortTermLossCarriedForward)),
                    LineItem('Long-term loss to carry forward', formatInr(s.longTermLossCarriedForward)),
                  ],
                ],
              ),
            ),
            if (s.warnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Notes(title: 'CHECK THESE', lines: s.warnings, color: const Color(0xFFE0B04A)),
            ],
            if (s.matchedLots.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionLabel('EACH SALE, MATCHED FIFO'),
              ...s.matchedLots.map((l) => _LotTile(lot: l)),
            ],
            if (s.steps.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Steps(steps: s.steps),
            ],
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Short-term 20% and long-term 12.5% on sales from 23 July 2024. Long-term gains up to ₹1.25 lakh a year '
                'are exempt. Surcharge, the 87A rebate, 2018 grandfathering and brokerage are not included. '
                'Confirm with a chartered accountant before you file.',
                style: TextStyle(color: kGray2, fontSize: 10, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExemptionBar extends StatelessWidget {
  const _ExemptionBar({required this.used, required this.limit});
  final double used;
  final double limit;

  @override
  Widget build(BuildContext context) {
    final f = limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(
                child: Text('LONG-TERM EXEMPTION', style: TextStyle(color: kGray2, fontSize: 9, letterSpacing: 1))),
            Text('${formatInr0(used)} of ${formatInr0(limit)}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: f, minHeight: 6, backgroundColor: kBorder, color: kGreen),
          ),
          const SizedBox(height: 6),
          Text('${formatInr0((limit - used).clamp(0, limit))} of long-term gains can still be booked tax-free this year.',
              style: const TextStyle(color: kGray1, fontSize: 10)),
        ],
      ),
    );
  }
}

class _LotTile extends StatelessWidget {
  const _LotTile({required this.lot});
  final MatchedLot lot;

  @override
  Widget build(BuildContext context) {
    final color = lot.gain >= 0 ? kGreen : kRed;
    return Panel(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(lot.symbol, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text(lot.longTerm ? 'LTCG' : 'STCG',
                      style: TextStyle(
                          color: lot.longTerm ? kGreen : kGray1, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1)),
                ]),
                const SizedBox(height: 3),
                Text(
                  '${lot.quantity.toStringAsFixed(0)} sh · ${formatDate(lot.buyDate)} → ${formatDate(lot.sellDate)} · ${lot.daysHeld}d',
                  style: const TextStyle(color: kGray2, fontSize: 10),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatInrSigned(lot.gain), style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('at ${lot.ratePercent.toStringAsFixed(lot.ratePercent % 1 == 0 ? 0 : 1)}%',
                  style: const TextStyle(color: kGray2, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes({required this.title, required this.lines, required this.color});
  final String title;
  final List<String> lines;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: color, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ...lines.map((l) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('· $l', style: const TextStyle(color: kGray1, fontSize: 11, height: 1.5)),
              )),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.steps});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          iconColor: kWhite,
          collapsedIconColor: kGray1,
          title: const Text('HOW THIS WAS WORKED OUT',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: kGray1)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${i + 1}. ${steps[i]}', style: const TextStyle(color: kGray1, fontSize: 11, height: 1.5)),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Trades ────────────────────────────────────────────────────────────────────

class _TradesTab extends ConsumerWidget {
  const _TradesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trades = ref.watch(tradesProvider);
    final fy = ref.watch(selectedFyProvider);
    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kWhite,
        foregroundColor: kBg,
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: kCard,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
          builder: (_) => const _TradeSheet(),
        ),
        child: const Icon(Icons.add),
      ),
      body: trades.when(
        loading: () => const LoadingShimmer(),
        error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(tradesProvider)),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No trades in FY $fy.',
                body: 'Tap + to log a buy or sell from your contract note. Log buys from earlier years too, so each sale can be matched to its purchase.',
              ),
            );
          }
          final buys = list.where((t) => t.isBuy).fold(0.0, (s, t) => s + t.totalAmount);
          final sells = list.where((t) => !t.isBuy).fold(0.0, (s, t) => s + t.totalAmount);
          return Column(
            children: [
              Container(
                color: kSurface,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(children: [
                  Expanded(child: Metric('TRADES', '${list.length}')),
                  Expanded(child: Metric('BOUGHT', formatInr0(buys), color: kGreen)),
                  Expanded(child: Metric('SOLD', formatInr0(sells), color: kRed, alignEnd: true)),
                ]),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 100),
                  itemCount: list.length,
                  itemBuilder: (context, i) => _TradeTile(
                    trade: list[i],
                    onDelete: () async {
                      try {
                        await ref.read(repoProvider).deleteTrade(list[i].id);
                      } catch (e) {
                        if (context.mounted) showMessage(context, e);
                      }
                      ref.invalidate(tradesProvider);
                      ref.invalidate(allTradesProvider);
                      ref.invalidate(taxSummaryProvider);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TradeSheet extends ConsumerStatefulWidget {
  const _TradeSheet();

  @override
  ConsumerState<_TradeSheet> createState() => _TradeSheetState();
}

class _TradeSheetState extends ConsumerState<_TradeSheet> {
  String? _symbol;
  String? _name;
  bool _buy = true;
  String _broker = 'Zerodha';
  DateTime _date = DateTime.now();
  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final hit = await pickStock(context, title: 'WHICH STOCK');
    if (hit == null) return;
    setState(() {
      _symbol = hit.symbol;
      _name = hit.name;
    });
  }

  Future<void> _save() async {
    final qty = int.tryParse(_qty.text.trim());
    final price = double.tryParse(_price.text.trim());
    if (_symbol == null) return showMessage(context, 'Choose the stock.');
    if (qty == null || qty < 1) return showMessage(context, 'Enter a whole number of shares.');
    if (price == null || price <= 0) return showMessage(context, 'Enter the price per share.');
    setState(() => _saving = true);
    try {
      await ref.read(repoProvider).addTrade(
          symbol: _symbol!, buy: _buy, quantity: qty, price: price, date: _date, broker: _broker, notes: _notes.text.trim());
      final fy = financialYearOf(_date);
      ref.read(selectedFyProvider.notifier).state = fy;
      ref.invalidate(tradesProvider);
      ref.invalidate(allTradesProvider);
      ref.invalidate(taxSummaryProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = (int.tryParse(_qty.text) ?? 0).toDouble() * (double.tryParse(_price.text) ?? 0.0);
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('LOG TRADE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 2)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _typeButton('BUY', _buy, kGreen, () => setState(() => _buy = true))),
              const SizedBox(width: 10),
              Expanded(child: _typeButton('SELL', !_buy, kRed, () => setState(() => _buy = false))),
            ]),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _choose,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                    color: kSurface, borderRadius: BorderRadius.circular(6), border: Border.all(color: kBorder)),
                child: Row(children: [
                  const Icon(Icons.search, size: 16, color: kGray1),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_symbol == null ? 'Choose stock' : '$_symbol · $_name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _symbol == null ? kGray2 : kWhite, fontSize: 13)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  decoration: fieldDecoration('SHARES', hint: '10'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: fieldDecoration('PRICE', prefix: '₹ '),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ]),
            if (total > 0) ...[
              const SizedBox(height: 8),
              Text('Total ${formatInr(total)}', style: const TextStyle(color: kGray1, fontSize: 11)),
            ],
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final d = await pickDate(context, _date);
                if (d != null) setState(() => _date = d);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                    color: kSurface, borderRadius: BorderRadius.circular(6), border: Border.all(color: kBorder)),
                child: Row(children: [
                  const Icon(Icons.calendar_today_outlined, size: 16, color: kGray1),
                  const SizedBox(width: 10),
                  Text(formatDate(_date), style: const TextStyle(color: kWhite, fontSize: 13)),
                  const Spacer(),
                  Text('FY ${financialYearOf(_date)}', style: const TextStyle(color: kGray2, fontSize: 11)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            ChoiceRow(options: brokers, selected: _broker, onSelect: (b) => setState(() => _broker = b)),
            const SizedBox(height: 12),
            TextField(controller: _notes, decoration: fieldDecoration('NOTES (OPTIONAL)')),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: _saving ? null : _save, child: Text('LOG ${_buy ? 'BUY' : 'SELL'}')),
          ],
        ),
      ),
    );
  }

  Widget _typeButton(String label, bool active, Color color, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : kSurface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: active ? color : kBorder),
          ),
          child: Text(label,
              style: TextStyle(color: active ? kBg : kGray1, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1)),
        ),
      );
}

class _TradeTile extends StatelessWidget {
  const _TradeTile({required this.trade, required this.onDelete});
  final Trade trade;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = trade.isBuy ? kGreen : kRed;
    return Dismissible(
      key: Key(trade.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: kRed,
        child: const Icon(Icons.delete_outline, color: kWhite, size: 20),
      ),
      onDismissed: (_) => onDelete(),
      child: Panel(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border.all(color: color), borderRadius: BorderRadius.circular(4)),
              child: Text(trade.type, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trade.symbol, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    '${trade.quantity.toStringAsFixed(0)} × ${formatInr(trade.pricePerUnit)}'
                    '${trade.broker == null ? '' : '  ·  ${trade.broker}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kGray2, fontSize: 11),
                  ),
                  Text(formatDate(trade.timestamp), style: const TextStyle(color: kGray2, fontSize: 10)),
                ],
              ),
            ),
            Text(formatInr(trade.totalAmount), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// ── What if ───────────────────────────────────────────────────────────────────

class _WhatIfTab extends ConsumerStatefulWidget {
  const _WhatIfTab();

  @override
  ConsumerState<_WhatIfTab> createState() => _WhatIfTabState();
}

class _WhatIfTabState extends ConsumerState<_WhatIfTab> {
  String? _symbol;
  final _qty = TextEditingController();
  final _price = TextEditingController();
  SaleSimulation? _result;
  bool _loading = false;

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final qty = int.tryParse(_qty.text.trim());
    final price = double.tryParse(_price.text.trim());
    if (_symbol == null) return showMessage(context, 'Choose a stock you hold.');
    if (qty == null || qty < 1) return showMessage(context, 'Enter how many shares to sell.');
    if (price == null || price <= 0) return showMessage(context, 'Enter a sell price.');
    setState(() => _loading = true);
    try {
      final r = await ref.read(repoProvider).simulate(symbol: _symbol!, quantity: qty, sellPrice: price);
      setState(() => _result = r);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Shares still held per symbol, from every logged trade.
  Map<String, double> _holdings(List<Trade> trades) {
    final m = <String, double>{};
    for (final t in trades) {
      m[t.symbol] = (m[t.symbol] ?? 0) + (t.isBuy ? t.quantity : -t.quantity);
    }
    m.removeWhere((_, q) => q <= 0);
    return m;
  }

  Future<void> _prefillPrice(String symbol) async {
    try {
      final s = await ref.read(repoProvider).stock(symbol);
      if (mounted && s.quote != null && _symbol == symbol) _price.text = s.quote!.price.toStringAsFixed(2);
    } catch (_) {
      // Leave the price for the user to type.
    }
  }

  @override
  Widget build(BuildContext context) {
    final held = _holdings(ref.watch(allTradesProvider).valueOrNull ?? const []);
    final r = _result;
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 100),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            'See the tax a sale would add before you place it, and what waiting until the shares turn long-term would save. Nothing is saved.',
            style: TextStyle(color: kGray1, fontSize: 12, height: 1.5),
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (held.isEmpty)
                const Text('Log your buys in the Trades tab first.', style: TextStyle(color: kGray2, fontSize: 12))
              else
                ChoiceRow(
                  options: held.keys.toList(),
                  labels: {for (final e in held.entries) e.key: '${e.key} · ${e.value.toStringAsFixed(0)}'},
                  selected: _symbol ?? '',
                  onSelect: (s) {
                    setState(() {
                      _symbol = s;
                      _qty.text = held[s]!.toStringAsFixed(0);
                      _price.clear();
                      _result = null;
                    });
                    _prefillPrice(s);
                  },
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: TextField(
                      controller: _qty, keyboardType: TextInputType.number, decoration: fieldDecoration('SHARES TO SELL')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: fieldDecoration('SELL PRICE', prefix: '₹ '),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              ElevatedButton(onPressed: _loading ? null : _run, child: Text(_loading ? 'WORKING…' : 'CALCULATE')),
            ],
          ),
        ),
        if (r != null) ...[
          const SizedBox(height: 16),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('IF YOU SELL TODAY', style: TextStyle(color: kGray2, fontSize: 10, letterSpacing: 2)),
                const SizedBox(height: 6),
                Text(formatInr(r.taxIfSoldToday),
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: r.taxIfSoldToday > 0 ? kRed : kWhite)),
                const Text('extra tax, including cess', style: TextStyle(color: kGray1, fontSize: 11)),
                const SizedBox(height: 12),
                LineItem('Sale value', formatInr(r.saleValue)),
                LineItem('Gain', formatInrSigned(r.gain), color: r.gain >= 0 ? kGreen : kRed),
                LineItem('Short-term part', formatInrSigned(r.shortTermPart)),
                LineItem('Long-term part', formatInrSigned(r.longTermPart)),
                LineItem('In hand after tax', formatInr(r.netAfterTax), bold: true),
              ],
            ),
          ),
          if (r.longTermFrom != null && r.taxIfSoldLongTerm != null) ...[
            const SizedBox(height: 12),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('IF YOU WAIT ${r.daysUntilLongTerm} DAYS',
                      style: const TextStyle(color: kGray2, fontSize: 10, letterSpacing: 2)),
                  const SizedBox(height: 6),
                  Text(formatInr(r.taxIfSoldLongTerm!), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  Text('selling on ${formatDate(r.longTermFrom!)} at the same price',
                      style: const TextStyle(color: kGray1, fontSize: 11)),
                  if ((r.taxSavedByWaiting ?? 0) > 0) ...[
                    const SizedBox(height: 10),
                    Text('Saves ${formatInr(r.taxSavedByWaiting!)}',
                        style: const TextStyle(color: kGreen, fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ],
              ),
            ),
          ],
          if (r.recommendation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Panel(child: Text(r.recommendation, style: const TextStyle(fontSize: 12, height: 1.6))),
          ],
          if (r.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Notes(title: 'CHECK THESE', lines: r.warnings, color: const Color(0xFFE0B04A)),
          ],
          if (r.matchedLots.isNotEmpty) ...[
            const SizedBox(height: 20),
            const SectionLabel('SHARES THIS SALE USES'),
            ...r.matchedLots.map((l) => _LotTile(lot: l)),
          ],
          if (r.steps.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Steps(steps: r.steps),
          ],
        ],
      ],
    );
  }
}
