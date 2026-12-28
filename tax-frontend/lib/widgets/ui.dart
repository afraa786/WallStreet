import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/stock_models.dart';
import '../data/providers/providers.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

/// Small spaced capitals that head each section.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2, color: kGray1)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// +1.25% in green or -0.40% in red.
class ChangeText extends StatelessWidget {
  const ChangeText(this.percent, {super.key, this.size = 11, this.prefix = ''});
  final double percent;
  final double size;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return Text('$prefix${formatChange(percent)}',
        style: TextStyle(fontSize: size, color: percent >= 0 ? kGreen : kRed, fontWeight: FontWeight.w700));
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16),
      padding: padding,
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: kBorder),
      ),
      child: child,
    );
  }
}

/// A label and value, stacked.
class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key, this.color = kWhite, this.alignEnd = false});
  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: kGray2, fontSize: 9, letterSpacing: 1)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// A label on the left and value on the right.
class LineItem extends StatelessWidget {
  const LineItem(this.label, this.value, {super.key, this.color = kWhite, this.bold = false});
  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: bold ? kWhite : kGray1, fontSize: 12, fontWeight: bold ? FontWeight.w700 : null)),
          ),
          Text(value,
              style: TextStyle(color: color, fontSize: bold ? 14 : 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.error, {super.key, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(child: Text('$error', style: const TextStyle(color: kRed, fontSize: 12))),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('RETRY', style: TextStyle(color: kWhite, fontSize: 11))),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.body});
  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: kGray2),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: kGray1, fontSize: 13)),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!, textAlign: TextAlign.center, style: const TextStyle(color: kGray2, fontSize: 12, height: 1.5)),
          ],
        ],
      ),
    );
  }
}

/// A row of small toggle chips, one selected.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({super.key, required this.options, required this.selected, required this.onSelect, this.labels});
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  final Map<String, String>? labels;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: options.map((o) {
        final active = o == selected;
        return GestureDetector(
          onTap: () => onSelect(o),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: active ? kWhite : kSurface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: kBorder),
            ),
            child: Text(labels?[o] ?? o,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: active ? kBg : kGray1)),
          ),
        );
      }).toList(),
    );
  }
}

/// Bottom sheet that searches NSE and BSE as you type and returns the stock picked.
Future<SearchHit?> pickStock(BuildContext context, {String title = 'FIND A STOCK'}) {
  return showModalBottomSheet<SearchHit>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (_) => _StockSearchSheet(title: title),
  );
}

class _StockSearchSheet extends ConsumerStatefulWidget {
  const _StockSearchSheet({required this.title});
  final String title;

  @override
  ConsumerState<_StockSearchSheet> createState() => _StockSearchSheetState();
}

class _StockSearchSheetState extends ConsumerState<_StockSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchProvider(_query));
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 12),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 2)),
            const SizedBox(height: 14),
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Company or ticker: Reliance, TCS, HDFCBANK',
                hintStyle: TextStyle(color: kGray2, fontSize: 12),
                prefixIcon: Icon(Icons.search, color: kGray2, size: 18),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: results.when(
                loading: () => const Center(child: CircularProgressIndicator(color: kWhite, strokeWidth: 2)),
                error: (e, _) => ErrorText(e),
                data: (hits) => hits.isEmpty
                    ? Center(
                        child: Text(_query.trim().length < 2 ? 'Type at least two letters.' : 'No NSE or BSE match.',
                            style: const TextStyle(color: kGray2, fontSize: 12)))
                    : ListView.separated(
                        itemCount: hits.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: kBorder),
                        itemBuilder: (_, i) {
                          final h = hits[i];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            subtitle: Text(h.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kGray2, fontSize: 11)),
                            trailing: Text(h.exchange, style: const TextStyle(color: kGray1, fontSize: 10, letterSpacing: 1)),
                            onTap: () => Navigator.of(context).pop(h),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Square ticker box used at the start of list rows.
class TickerBox extends StatelessWidget {
  const TickerBox(this.symbol, {super.key, this.color = kWhite});
  final String symbol;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final short = symbol.length > 4 ? symbol.substring(0, 4) : symbol;
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(4)),
      child: Text(short, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

InputDecoration fieldDecoration(String label, {String? hint, String? prefix}) => InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      labelStyle: const TextStyle(color: kGray2, fontSize: 11, letterSpacing: 1),
      hintStyle: const TextStyle(color: kGray2, fontSize: 12),
    );

void showMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$message')));
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial) => showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(colorScheme: const ColorScheme.dark(primary: kWhite, surface: kCard)),
        child: child!,
      ),
    );
