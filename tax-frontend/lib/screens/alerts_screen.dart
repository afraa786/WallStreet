import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers/providers.dart';
import '../services/alert_watcher.dart';
import '../services/user_prefs.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/ui.dart';

/// Opens the sheet to set a price alert. Leave [stockId] null to pick a stock first.
Future<void> showCreateAlertSheet(BuildContext context, WidgetRef ref,
    {String? stockId, String? symbol, double? currentPrice}) async {
  var id = stockId;
  var sym = symbol;
  if (id == null) {
    final hit = await pickStock(context, title: 'ALERT FOR');
    if (hit == null || !context.mounted) return;
    id = hit.stockId;
    sym = hit.symbol;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (_) => _AlertSheet(stockId: id!, symbol: sym ?? tickerOf(id), currentPrice: currentPrice),
  );
}

class _AlertSheet extends ConsumerStatefulWidget {
  const _AlertSheet({required this.stockId, required this.symbol, this.currentPrice});
  final String stockId;
  final String symbol;
  final double? currentPrice;

  @override
  ConsumerState<_AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends ConsumerState<_AlertSheet> {
  bool _above = true;
  final _price = TextEditingController();
  late final TextEditingController _email = TextEditingController(text: ref.read(alertEmailProvider));
  bool _saving = false;

  @override
  void dispose() {
    _price.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final target = double.tryParse(_price.text.trim());
    final email = _email.text.trim();
    final byEmail = ref.read(repoProvider).alertsByEmail;
    if (target == null || target <= 0) return showMessage(context, 'Enter a target price.');
    if (byEmail && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return showMessage(context, 'Enter the email to notify.');
    }
    setState(() => _saving = true);
    try {
      if (byEmail) {
        await ref.read(alertEmailProvider.notifier).update(email);
      } else {
        await AlertNotifications.requestPermission();
      }
      await ref.read(repoProvider).createAlert(stockId: widget.stockId, above: _above, target: target, email: email);
      ref.invalidate(alertsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        showMessage(context, 'Alert set for ${widget.symbol}');
      }
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final byEmail = ref.watch(repoProvider).alertsByEmail;
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ALERT · ${widget.symbol}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 2)),
          if (widget.currentPrice != null) ...[
            const SizedBox(height: 4),
            Text('Now ${formatInr(widget.currentPrice!)}', style: const TextStyle(color: kGray2, fontSize: 11)),
          ],
          const SizedBox(height: 16),
          ChoiceRow(
            options: const ['above', 'below'],
            labels: const {'above': 'RISES ABOVE', 'below': 'FALLS BELOW'},
            selected: _above ? 'above' : 'below',
            onSelect: (v) => setState(() => _above = v == 'above'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: fieldDecoration('TARGET PRICE', prefix: '₹ '),
          ),
          if (byEmail) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: fieldDecoration('EMAIL ME AT', hint: 'you@example.com'),
            ),
          ],
          const SizedBox(height: 8),
          Text(
              byEmail
                  ? 'Checked every 5 minutes while NSE is open. The alert switches off after it fires.'
                  : 'You get a phone notification, even when the app is closed. Checked about every 15 minutes '
                      'while your phone is online. The alert switches off after it fires.',
              style: const TextStyle(color: kGray2, fontSize: 10)),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: _saving ? null : _save, child: const Text('SET ALERT')),
        ],
      ),
    );
  }
}

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertsProvider);
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/')),
        title: const Text('ALERTS'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kWhite,
        foregroundColor: kBg,
        onPressed: () => showCreateAlertSheet(context, ref),
        child: const Icon(Icons.add_alert_outlined),
      ),
      body: alerts.when(
        loading: () => const LoadingShimmer(),
        error: (e, _) => ErrorText(e, onRetry: () => ref.invalidate(alertsProvider)),
        data: (list) => list.isEmpty
            ? const Center(
                child: EmptyState(
                  icon: Icons.notifications_none,
                  title: 'No active alerts.',
                  body: 'Get notified when a stock crosses your price.',
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 100),
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final a = list[i];
                  final color = a.isAbove ? kGreen : kRed;
                  return Dismissible(
                    key: Key(a.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      color: kRed,
                      child: const Icon(Icons.delete_outline, color: kWhite, size: 20),
                    ),
                    onDismissed: (_) async {
                      try {
                        await ref.read(repoProvider).deleteAlert(a.id);
                      } catch (e) {
                        if (context.mounted) showMessage(context, e);
                      }
                      ref.invalidate(alertsProvider);
                    },
                    child: Panel(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          TickerBox(a.symbol, color: color),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.stockName.isEmpty ? a.symbol : a.stockName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 3),
                                Text(a.notifyEmail.isEmpty ? 'Phone notification' : a.notifyEmail,
                                    style: const TextStyle(color: kGray2, fontSize: 10)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(a.isAbove ? 'ABOVE' : 'BELOW',
                                  style: TextStyle(color: color, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(formatInr(a.targetPrice), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
