import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models/models.dart';

// Plain Helvetica, "Rs." instead of the rupee sign: no boxes, no missing glyphs.
final _money = NumberFormat('#,##,##0.00', 'en_IN');
String _rs(num v) => 'Rs. ${_money.format(v)}';
final _date = DateFormat('dd MMM yyyy');

const _ink = PdfColor.fromInt(0xFF151319);
const _muted = PdfColor.fromInt(0xFF6B6670);
const _line = PdfColor.fromInt(0xFFD9D4CE);

pw.TextStyle _s(double size, {bool bold = false, PdfColor color = _ink}) =>
    pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color);

pw.Widget _cell(String text, {bool bold = false, pw.TextAlign align = pw.TextAlign.left}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: pw.Text(text, style: _s(10, bold: bold), textAlign: align),
    );

Future<Uint8List> buildInvoicePdf(AppInvoice inv) async {
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (ctx) => [
        pw.Text('TAX INVOICE', style: _s(20, bold: true)),
        pw.SizedBox(height: 4),
        pw.Text('Invoice ${inv.invoiceNo}   Date ${_date.format(inv.createdAt.toLocal())}', style: _s(10, color: _muted)),
        pw.SizedBox(height: 24),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('Sold by', style: _s(9, color: _muted)),
                pw.Text(inv.sellerName, style: _s(11, bold: true)),
                if (inv.sellerAddress.isNotEmpty) pw.Text(inv.sellerAddress, style: _s(10)),
                if (inv.sellerGstin.isNotEmpty) pw.Text('GSTIN ${inv.sellerGstin}', style: _s(10)),
              ]),
            ),
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('Bill to', style: _s(9, color: _muted)),
                pw.Text(inv.billToName, style: _s(11, bold: true)),
                if (inv.billToAddress.isNotEmpty) pw.Text(inv.billToAddress, style: _s(10)),
                if (inv.billToPhone.isNotEmpty) pw.Text('Mobile ${inv.billToPhone}', style: _s(10)),
              ]),
            ),
          ],
        ),
        pw.SizedBox(height: 24),
        pw.Table(
          border: const pw.TableBorder(bottom: pw.BorderSide(color: _line, width: 0.6)),
          columnWidths: {
            0: const pw.FlexColumnWidth(4),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(1.6),
            3: const pw.FlexColumnWidth(1.6),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF4F1EC)),
              children: [
                _cell('Item', bold: true),
                _cell('Qty', bold: true, align: pw.TextAlign.center),
                _cell('Unit price', bold: true, align: pw.TextAlign.right),
                _cell('Amount', bold: true, align: pw.TextAlign.right),
              ],
            ),
            for (final it in inv.items)
              pw.TableRow(children: [
                _cell('${it['name'] ?? ''}${(it['sku'] ?? '').toString().isEmpty ? '' : ' (${it['sku']})'}'),
                _cell('${it['qty'] ?? 0}', align: pw.TextAlign.center),
                _cell(_rs((it['unit_price'] as num?) ?? 0), align: pw.TextAlign.right),
                _cell(_rs(((it['unit_price'] as num?) ?? 0) * ((it['qty'] as num?) ?? 0)), align: pw.TextAlign.right),
              ]),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 220,
            child: pw.Column(children: [
              _totalRow('Subtotal', _rs(inv.subtotal)),
              _totalRow('Shipping', inv.shipping == 0 ? 'Free' : _rs(inv.shipping)),
              _totalRow('Tax included (GST)', _rs(inv.tax)),
              pw.Divider(color: _line),
              _totalRow('Total', _rs(inv.total), bold: true),
            ]),
          ),
        ),
        pw.SizedBox(height: 20),
        pw.Text('Payment: Cash on delivery', style: _s(10)),
        if (inv.notes.isNotEmpty) ...[
          pw.SizedBox(height: 12),
          pw.Text('Notes: ${inv.notes}', style: _s(10, color: _muted)),
        ],
        pw.SizedBox(height: 32),
        pw.Text('This is a computer generated invoice.', style: _s(8, color: _muted)),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _totalRow(String label, String value, {bool bold = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(children: [
        pw.Expanded(child: pw.Text(label, style: _s(10, bold: bold))),
        pw.Text(value, style: _s(10, bold: bold)),
      ]),
    );

/// Monthly sales report: totals, status counts, top products, and all orders.
Future<Uint8List> buildMonthlyReportPdf({
  required DateTime month,
  required List<AppOrder> orders,
}) async {
  final live = orders.where((o) => o.status != 'cancelled').toList();
  final revenue = live.fold<double>(0, (s, o) => s + o.total);
  final tax = live.fold<double>(0, (s, o) => s + o.tax);
  final shipping = live.fold<double>(0, (s, o) => s + o.shipping);
  final statusCounts = <String, int>{};
  for (final o in orders) {
    statusCounts[o.status] = (statusCounts[o.status] ?? 0) + 1;
  }
  final products = <String, ({int qty, double amount})>{};
  for (final o in live) {
    for (final it in o.items) {
      final name = '${it['name'] ?? ''}';
      final qty = (it['qty'] as num?)?.toInt() ?? 0;
      final amount = ((it['unit_price'] as num?)?.toDouble() ?? 0) * qty;
      final prev = products[name];
      products[name] = (qty: (prev?.qty ?? 0) + qty, amount: (prev?.amount ?? 0) + amount);
    }
  }
  final top = products.entries.toList()..sort((a, b) => b.value.amount.compareTo(a.value.amount));
  final rows = [...orders]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  final monthLabel = DateFormat('MMMM yyyy').format(month);

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      header: (ctx) => pw.Text('IOT KIT  |  Sales report  |  $monthLabel', style: _s(9, color: _muted)),
      footer: (ctx) => pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: _s(8, color: _muted)),
      build: (ctx) => [
        pw.Text('Sales report: $monthLabel', style: _s(18, bold: true)),
        pw.SizedBox(height: 16),
        pw.Row(children: [
          _kpi('Orders', '${orders.length}'),
          _kpi('Cancelled', '${statusCounts['cancelled'] ?? 0}'),
          _kpi('Revenue', _rs(revenue)),
        ]),
        pw.SizedBox(height: 8),
        pw.Row(children: [
          _kpi('Tax included', _rs(tax)),
          _kpi('Shipping', _rs(shipping)),
          _kpi('Delivered', '${statusCounts['delivered'] ?? 0}'),
        ]),
        pw.SizedBox(height: 24),
        pw.Text('Top products', style: _s(12, bold: true)),
        pw.SizedBox(height: 6),
        pw.Table(
          border: const pw.TableBorder(bottom: pw.BorderSide(color: _line, width: 0.6)),
          columnWidths: {0: const pw.FlexColumnWidth(4), 1: const pw.FlexColumnWidth(1), 2: const pw.FlexColumnWidth(2)},
          children: [
            pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF4F1EC)), children: [
              _cell('Product', bold: true),
              _cell('Qty', bold: true, align: pw.TextAlign.center),
              _cell('Amount', bold: true, align: pw.TextAlign.right),
            ]),
            for (final e in top.take(15))
              pw.TableRow(children: [
                _cell(e.key),
                _cell('${e.value.qty}', align: pw.TextAlign.center),
                _cell(_rs(e.value.amount), align: pw.TextAlign.right),
              ]),
          ],
        ),
        pw.SizedBox(height: 24),
        pw.Text('All orders', style: _s(12, bold: true)),
        pw.SizedBox(height: 6),
        pw.Table(
          border: const pw.TableBorder(bottom: pw.BorderSide(color: _line, width: 0.6)),
          columnWidths: {
            0: const pw.FlexColumnWidth(1.3),
            1: const pw.FlexColumnWidth(1.4),
            2: const pw.FlexColumnWidth(1.4),
            3: const pw.FlexColumnWidth(1.6),
          },
          children: [
            pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF4F1EC)), children: [
              _cell('Order', bold: true),
              _cell('Date', bold: true),
              _cell('Status', bold: true),
              _cell('Total', bold: true, align: pw.TextAlign.right),
            ]),
            for (final o in rows)
              pw.TableRow(children: [
                _cell(o.id.substring(0, 8).toUpperCase()),
                _cell(_date.format(o.createdAt.toLocal())),
                _cell(o.status),
                _cell(_rs(o.total), align: pw.TextAlign.right),
              ]),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _kpi(String label, String value) => pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 8),
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _line, width: 0.6), borderRadius: pw.BorderRadius.circular(6)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(label, style: _s(9, color: _muted)),
          pw.SizedBox(height: 4),
          pw.Text(value, style: _s(13, bold: true)),
        ]),
      ),
    );
