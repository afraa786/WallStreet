import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/trade_model.dart';
import '../data/providers/trade_providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/loading_shimmer.dart';

const _exchanges = ['WazirX', 'CoinDCX', 'Zebpay', 'Binance', 'Coinbase', 'Manual'];
const _fys = ['2025-26', '2024-25', '2023-24', 'All'];

class TradesScreen extends ConsumerStatefulWidget {
  const TradesScreen({super.key});

  @override
  ConsumerState<TradesScreen> createState() => _TradesScreenState();
}

class _TradesScreenState extends ConsumerState<TradesScreen> {
  // Form controllers
  final _coinCtrl     = TextEditingController();
  final _qtyCtrl      = TextEditingController();
  final _priceCtrl    = TextEditingController();
  final _notesCtrl    = TextEditingController();
  String _tradeType   = 'BUY';
  String _exchange    = 'Manual';
  DateTime _tradeDate = DateTime.now();

  @override
  void dispose() {
    _coinCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _total {
    final q = double.tryParse(_qtyCtrl.text) ?? 0;
    final p = double.tryParse(_priceCtrl.text) ?? 0;
    return q * p;
  }

  double get _tds => _tradeType == 'SELL' ? _total * 0.01 : 0;

  Future<void> _submit(BuildContext context) async {
    final coin  = _coinCtrl.text.trim();
    final qty   = double.tryParse(_qtyCtrl.text.trim());
    final price = double.tryParse(_priceCtrl.text.trim());

    if (coin.isEmpty || qty == null || qty <= 0 || price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fill all fields with valid numbers.')));
      return;
    }

    try {
      await ref.read(tradeRepositoryProvider).addTrade(
            coinSymbol:   coin,
            type:         _tradeType,
            quantity:     qty,
            pricePerUnit: price,
            timestamp:    _tradeDate,
            exchangeName: _exchange,
            notes:        _notesCtrl.text.trim(),
          );
      _coinCtrl.clear();
      _qtyCtrl.clear();
      _priceCtrl.clear();
      _notesCtrl.clear();
      setState(() {
        _tradeType = 'BUY';
        _tradeDate = DateTime.now();
      });
      if (context.mounted) Navigator.of(context).pop();
      ref.invalidate(tradesProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _delete(BuildContext context, TradeModel trade) async {
    try {
      await ref.read(tradeRepositoryProvider).deleteTrade(trade.id);
      ref.invalidate(tradesProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tradeDate,
      firstDate: DateTime(2018),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(primary: kWhite, surface: kCard),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _tradeDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final trades = ref.watch(tradesProvider);
    final fy     = ref.watch(selectedFyProvider);

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('TRADES'),
        actions: [
          // FY selector
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: fy ?? 'All',
              dropdownColor: kCard,
              style: const TextStyle(color: kWhite, fontSize: 12),
              items: _fys
                  .map((f) => DropdownMenuItem(
                      value: f,
                      child: Text(f,
                          style: const TextStyle(color: kWhite, fontSize: 12))))
                  .toList(),
              onChanged: (v) => ref.read(selectedFyProvider.notifier).state =
                  v == 'All' ? null : v,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kWhite,
        foregroundColor: kBg,
        onPressed: () => _showAddSheet(context),
        child: const Icon(Icons.add),
      ),
      body: trades.when(
        loading: () => const LoadingShimmer(),
        error: (e, _) => Center(
            child: Text(e.toString(),
                style: const TextStyle(color: kRed, fontSize: 12))),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.receipt_long_outlined,
                    size: 56, color: kGray2),
                const SizedBox(height: 16),
                Text('No trades for ${fy ?? 'all years'}.',
                    style: const TextStyle(color: kGray2, fontSize: 13)),
                const SizedBox(height: 8),
                const Text('Tap + to log a trade.',
                    style: TextStyle(color: kGray2, fontSize: 12)),
              ]),
            );
          }

          // Summary bar
          final buys  = list.where((t) => t.isBuy).toList();
          final sells = list.where((t) => !t.isBuy).toList();
          final buyTotal  = buys.fold(0.0,  (s, t) => s + t.totalAmount);
          final sellTotal = sells.fold(0.0, (s, t) => s + t.totalAmount);
          final tdsTotal  = sells.fold(0.0, (s, t) => s + t.tdsPaid);

          return Column(
            children: [
              // Summary row
              Container(
                color: kSurface,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _summaryItem('BUYS', list.length.toString(), kWhite),
                    _summaryItem('BUY VAL', formatInr(buyTotal), kGreen),
                    _summaryItem('SELL VAL', formatInr(sellTotal), kRed),
                    _summaryItem('TDS PAID', formatInr(tdsTotal), kGray1),
                  ],
                ),
              ),

              // Trade list
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 100),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final t = list[i];
                    return _TradeTile(
                      trade: t,
                      onDelete: () => _delete(context, t),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: kGray2, fontSize: 9, letterSpacing: 1)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      );

  // ── Add trade bottom sheet ──────────────────────────────────────────────────

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('LOG TRADE',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2)),
                const SizedBox(height: 20),

                // BUY / SELL toggle
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setSheet(() => _tradeType = 'BUY'),
                      child: _typeBtn('BUY', _tradeType == 'BUY', kGreen),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setSheet(() => _tradeType = 'SELL'),
                      child: _typeBtn('SELL', _tradeType == 'SELL', kRed),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),

                // Coin
                _field(_coinCtrl, 'COIN SYMBOL', 'BTC, ETH, SOL...'),
                const SizedBox(height: 12),

                // Qty + Price
                Row(children: [
                  Expanded(child: _fieldNum(_qtyCtrl, 'QUANTITY', '0.5')),
                  const SizedBox(width: 10),
                  Expanded(child: _fieldNum(_priceCtrl, 'PRICE (INR)', '6000000')),
                ]),
                const SizedBox(height: 12),

                // Live total preview
                ValueListenableBuilder(
                  valueListenable: _qtyCtrl,
                  builder: (_, __, ___) => ValueListenableBuilder(
                    valueListenable: _priceCtrl,
                    builder: (_, __, ___) {
                      final tot = _total;
                      final tds = _tds;
                      if (tot == 0) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: kSurface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: kBorder)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              const Text('TOTAL',
                                  style: TextStyle(color: kGray2, fontSize: 10)),
                              Text(formatInr(tot),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 14)),
                            ]),
                            if (tds > 0)
                              Column(crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                const Text('TDS (1%)',
                                    style: TextStyle(color: kGray2, fontSize: 10)),
                                Text(formatInr(tds),
                                    style: const TextStyle(
                                        color: kRed,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                              ]),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Exchange
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                      color: kSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: kBorder)),
                  child: DropdownButton<String>(
                    value: _exchange,
                    isExpanded: true,
                    dropdownColor: kCard,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(color: kWhite, fontSize: 13),
                    items: _exchanges
                        .map((e) => DropdownMenuItem(
                            value: e,
                            child: Text(e)))
                        .toList(),
                    onChanged: (v) => setSheet(() => _exchange = v!),
                  ),
                ),
                const SizedBox(height: 12),

                // Date picker
                GestureDetector(
                  onTap: () async {
                    await _pickDate(ctx);
                    setSheet(() {});
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                        color: kSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: kBorder)),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 16, color: kGray1),
                      const SizedBox(width: 10),
                      Text(
                        '${_tradeDate.day.toString().padLeft(2, '0')} '
                        '${_monthName(_tradeDate.month)} '
                        '${_tradeDate.year}',
                        style: const TextStyle(color: kWhite, fontSize: 13),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),

                // Notes
                _field(_notesCtrl, 'NOTES (OPTIONAL)', 'e.g. DCA buy'),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: () => _submit(ctx),
                  child: Text('LOG ${_tradeType}'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeBtn(String label, bool active, Color activeColor) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? activeColor : kSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: active ? activeColor : kBorder),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(
                color: active ? kBg : kGray1,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                letterSpacing: 1)),
      );

  Widget _field(TextEditingController ctrl, String label, String hint) =>
      TextField(
        controller: ctrl,
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle:
              const TextStyle(color: kGray2, fontSize: 11, letterSpacing: 1),
          hintStyle: const TextStyle(color: kGray2, fontSize: 12),
        ),
      );

  Widget _fieldNum(TextEditingController ctrl, String label, String hint) =>
      TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle:
              const TextStyle(color: kGray2, fontSize: 11, letterSpacing: 1),
          hintStyle: const TextStyle(color: kGray2, fontSize: 12),
        ),
      );

  String _monthName(int m) => const [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m];
}

// ── Trade tile ────────────────────────────────────────────────────────────────

class _TradeTile extends StatelessWidget {
  const _TradeTile({required this.trade, required this.onDelete});
  final TradeModel trade;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isUp = trade.isBuy;
    final color = isUp ? kGreen : kRed;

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
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: kBorder)),
        child: Row(
          children: [
            // Type indicator
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  border: Border.all(color: color),
                  borderRadius: BorderRadius.circular(4)),
              child: Text(trade.type,
                  style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5)),
            ),
            const SizedBox(width: 12),

            // Coin + date + exchange
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trade.coinSymbol,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    '${trade.quantity} × ${formatInr(trade.pricePerUnit)}  ·  ${trade.exchangeName}',
                    style: const TextStyle(color: kGray2, fontSize: 11),
                  ),
                  Text(
                    _fmt(trade.timestamp),
                    style: const TextStyle(color: kGray2, fontSize: 10),
                  ),
                ],
              ),
            ),

            // Total + TDS
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(formatInr(trade.totalAmount),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              if (trade.tdsPaid > 0)
                Text('TDS ${formatInr(trade.tdsPaid)}',
                    style:
                        const TextStyle(color: kRed, fontSize: 10)),
            ]),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')} '
      '${const ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][dt.month]} '
      '${dt.year}';
}
