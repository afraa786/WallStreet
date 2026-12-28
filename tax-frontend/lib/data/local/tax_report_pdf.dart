import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/tax_models.dart';
import 'tax_engine.dart' show money;

const _ink = PdfColor.fromInt(0xFF171717);
const _muted = PdfColor.fromInt(0xFF6E6E6E);
const _line = PdfColor.fromInt(0xFFE1E1E1);
const _headBg = PdfColor.fromInt(0xFFF5F5F5);
const _green = PdfColor.fromInt(0xFF1F8A6E);
const _red = PdfColor.fromInt(0xFFC83C37);
final _day = DateFormat('dd MMM yyyy');

/// The built-in PDF fonts have no rupee sign, so amounts are written "Rs. 1,25,000.00".
String _ascii(String s) =>
    s.replaceAll('-₹', '-Rs. ').replaceAll('₹', 'Rs. ').replaceAll('×', 'x').replaceAll('—', '-').replaceAll('–', '-');

String _rs(double v) => _ascii(money(v));
String _num(double v) => money(v).replaceAll('₹', '');
String _plain(double v) => v == v.roundToDouble() ? v.toInt().toString() : '$v';

/// Capital gains report for one financial year: summary, matched lots, and the working.
Future<Uint8List> buildTaxReportPdf(TaxSummary s) async {
  final doc = pw.Document(title: 'WallStreet capital gains FY ${s.financialYear}');
  pw.TextStyle st(double size, {bool bold = false, bool italic = false, PdfColor color = _ink}) => pw.TextStyle(
        fontSize: size,
        color: color,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
      );

  pw.Widget box(String label, String value, PdfColor color) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _line)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label, style: st(8.5, color: _muted)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: st(14, bold: true, color: color)),
          ]),
        ),
      );

  pw.Widget cell(String text, {pw.TextAlign align = pw.TextAlign.left, PdfColor color = _ink, bool bold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Text(text, textAlign: align, style: st(8.5, color: color, bold: bold)),
      );

  final rows = <(String, double, bool)>[
    ('Short-term gains', s.shortTermGain, false),
    ('Short-term losses', s.shortTermLoss, false),
    ('Long-term gains', s.longTermGain, false),
    ('Long-term losses', s.longTermLoss, false),
    ('Net short-term after set-off', s.netShortTermGain, false),
    ('Net long-term after set-off', s.netLongTermGain, false),
    ('Long-term exemption used (limit ${_rs(s.ltcgExemptionLimit)})', s.ltcgExemptionUsed, false),
    ('Tax on short-term gains', s.shortTermTax, false),
    ('Tax on long-term gains', s.longTermTax, false),
    ('Health and education cess (4%)', s.cess, false),
    ('Total tax', s.totalTax, true),
    ('Short-term loss to carry forward', s.shortTermLossCarriedForward, false),
    ('Long-term loss to carry forward', s.longTermLossCarriedForward, false),
  ];

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 44),
    build: (_) => [
      pw.Text('WallStreet capital gains report', style: st(20, bold: true)),
      pw.SizedBox(height: 4),
      pw.Text('Listed equity shares, FY ${s.financialYear}  |  generated ${_day.format(DateTime.now())}',
          style: st(10, color: _muted)),
      pw.SizedBox(height: 18),
      pw.Row(children: [
        box('Short-term gain (111A)', _rs(s.netShortTermGain), _ink),
        box('Taxable long-term gain (112A)', _rs(s.taxableLongTermGain), _ink),
        box('Tax payable incl. cess', _rs(s.totalTax), _red),
      ]),
      pw.SizedBox(height: 18),
      pw.Table(
        border: pw.TableBorder.all(color: _line),
        columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(1.4)},
        children: [
          for (final r in rows)
            pw.TableRow(
              decoration: r.$3 ? const pw.BoxDecoration(color: _headBg) : null,
              children: [cell(r.$1, bold: r.$3), cell(_rs(r.$2), align: pw.TextAlign.right, bold: r.$3)],
            ),
        ],
      ),
      pw.SizedBox(height: 18),
      if (s.warnings.isNotEmpty) ...[
        pw.Text('Check these', style: st(11, bold: true)),
        pw.SizedBox(height: 4),
        for (final w in s.warnings) pw.Text('- ${_ascii(w)}', style: st(9)),
        pw.SizedBox(height: 12),
      ],
      pw.Text(
        'Rates: short-term 20% and long-term 12.5% on sales from 23 July 2024 (15% and 10% before). '
        'Long-term gains up to Rs. 1.25 lakh a year are exempt from FY 2024-25. Shares held for more than '
        '12 months are long-term. Short-term losses are set off against short-term and then long-term gains; '
        'long-term losses only against long-term gains. Surcharge, the Section 87A rebate and the 31 Jan 2018 '
        'grandfathering of cost are not applied. Brokerage and other selling costs are not deducted. '
        'This report is prepared from trades you entered. It is not tax advice: confirm the figures with a '
        'chartered accountant before filing Schedule CG of your return.',
        textAlign: pw.TextAlign.justify,
        style: st(8.5, italic: true, color: _muted),
      ),
      pw.NewPage(),
      pw.Text('Sells matched to buys (first in, first out)', style: st(14, bold: true)),
      pw.SizedBox(height: 10),
      if (s.matchedLots.isEmpty)
        pw.Text('No sells in this financial year.', style: st(10, color: _muted))
      else
        pw.Table(
          border: pw.TableBorder.all(color: _line),
          columnWidths: const {
            0: pw.FlexColumnWidth(1.6),
            1: pw.FlexColumnWidth(0.8),
            2: pw.FlexColumnWidth(1.3),
            3: pw.FlexColumnWidth(1.2),
            4: pw.FlexColumnWidth(1.3),
            5: pw.FlexColumnWidth(1.2),
            6: pw.FlexColumnWidth(0.8),
            7: pw.FlexColumnWidth(0.7),
            8: pw.FlexColumnWidth(1.4),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: _headBg),
              children: [
                for (final h in ['Stock', 'Qty', 'Bought', 'Buy price', 'Sold', 'Sell price', 'Days', 'Term', 'Gain'])
                  cell(h, bold: true),
              ],
            ),
            for (final l in s.matchedLots)
              pw.TableRow(children: [
                cell(l.symbol),
                cell(_plain(l.quantity), align: pw.TextAlign.right),
                cell(_day.format(l.buyDate)),
                cell(_num(l.buyPrice), align: pw.TextAlign.right),
                cell(_day.format(l.sellDate)),
                cell(_num(l.sellPrice), align: pw.TextAlign.right),
                cell('${l.daysHeld}', align: pw.TextAlign.right),
                cell(l.longTerm ? 'LT' : 'ST', align: pw.TextAlign.center),
                cell(_num(l.gain), align: pw.TextAlign.right, color: l.gain < 0 ? _red : _green),
              ]),
          ],
        ),
      pw.NewPage(),
      pw.Text('How the numbers were worked out', style: st(14, bold: true)),
      pw.SizedBox(height: 10),
      for (var i = 0; i < s.steps.length; i++)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Text('${i + 1}.  ${_ascii(s.steps[i])}', style: st(9.5)),
        ),
    ],
  ));
  return doc.save();
}
