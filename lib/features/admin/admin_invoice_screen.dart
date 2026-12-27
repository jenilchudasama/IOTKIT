import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../core/config/formatters.dart';
import '../../core/logging/log.dart';
import '../../core/pdf/documents.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';

final invoiceProvider = FutureProvider.family<AppInvoice?, String>((ref, orderId) {
  return ref.watch(adminRepositoryProvider).invoiceFor(orderId);
});

/// The invoice is created automatically when the order is confirmed.
/// Admin can edit it here, then download the PDF. Customers cannot see it.
class AdminInvoiceScreen extends ConsumerWidget {
  const AdminInvoiceScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(invoiceProvider(orderId));
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice')),
      body: SafeArea(
        child: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => const ErrorView(message: 'Could not load the invoice.'),
          data: (inv) => inv == null
              ? const EmptyView(title: 'No invoice yet', body: 'The invoice is created when the order is confirmed.')
              : _InvoiceForm(invoice: inv, key: ValueKey(inv.id)),
        ),
      ),
    );
  }
}

class _InvoiceForm extends ConsumerStatefulWidget {
  const _InvoiceForm({super.key, required this.invoice});

  final AppInvoice invoice;

  @override
  ConsumerState<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends ConsumerState<_InvoiceForm> {
  late final _billName = TextEditingController(text: widget.invoice.billToName);
  late final _billPhone = TextEditingController(text: widget.invoice.billToPhone);
  late final _billAddress = TextEditingController(text: widget.invoice.billToAddress);
  late final _sellerName = TextEditingController(text: widget.invoice.sellerName);
  late final _sellerGstin = TextEditingController(text: widget.invoice.sellerGstin);
  late final _sellerAddress = TextEditingController(text: widget.invoice.sellerAddress);
  late final _notes = TextEditingController(text: widget.invoice.notes);
  late final List<TextEditingController> _prices = [
    for (final it in widget.invoice.items) TextEditingController(text: '${(it['unit_price'] as num?) ?? 0}'),
  ];
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_billName, _billPhone, _billAddress, _sellerName, _sellerGstin, _sellerAddress, _notes, ..._prices]) {
      c.dispose();
    }
    super.dispose();
  }

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  List<Map<String, dynamic>> _items() {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < widget.invoice.items.length; i++) {
      final it = Map<String, dynamic>.from(widget.invoice.items[i]);
      it['unit_price'] = double.tryParse(_prices[i].text.trim()) ?? ((it['unit_price'] as num?) ?? 0);
      out.add(it);
    }
    return out;
  }

  Future<bool> _save() async {
    final items = _items();
    final subtotal = items.fold<double>(0, (s, it) => s + ((it['unit_price'] as num) * ((it['qty'] as num?) ?? 0)));
    final shipping = widget.invoice.shipping;
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).saveInvoice(id: widget.invoice.id, values: {
        'bill_to_name': _billName.text.trim(),
        'bill_to_phone': _billPhone.text.trim(),
        'bill_to_address': _billAddress.text.trim(),
        'seller_name': _sellerName.text.trim(),
        'seller_gstin': _sellerGstin.text.trim(),
        'seller_address': _sellerAddress.text.trim(),
        'notes': _notes.text.trim(),
        'items': items,
        'subtotal': subtotal,
        'total': subtotal + shipping,
      });
      ref.invalidate(invoiceProvider(widget.invoice.orderId));
      return true;
    } catch (e, s) {
      logError('save invoice', e, s);
      _snack('Could not save the invoice.');
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    if (!await _save()) return;
    try {
      final fresh = await ref.read(adminRepositoryProvider).invoiceFor(widget.invoice.orderId);
      if (fresh == null) return;
      final bytes = await buildInvoicePdf(fresh);
      await Printing.sharePdf(bytes: bytes, filename: '${fresh.invoiceNo}.pdf');
    } catch (e, s) {
      logError('invoice pdf', e, s);
      _snack('Could not create the PDF.');
    }
  }

  Widget _f(TextEditingController c, String label, {int lines = 1, TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: c, maxLines: lines, keyboardType: type, decoration: InputDecoration(labelText: label)),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inv = widget.invoice;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(inv.invoiceNo, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Created ${formatDate(inv.createdAt)}', style: theme.textTheme.bodySmall),
        const SizedBox(height: 20),
        Text('Bill to', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _f(_billName, 'Customer name'),
        _f(_billPhone, 'Mobile', type: TextInputType.phone),
        _f(_billAddress, 'Address', lines: 2),
        const SizedBox(height: 8),
        Text('Sold by', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _f(_sellerName, 'Seller name'),
        _f(_sellerGstin, 'GSTIN (optional)'),
        _f(_sellerAddress, 'Seller address', lines: 2),
        const SizedBox(height: 8),
        Text('Items', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (var i = 0; i < inv.items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${inv.items[i]['name']} x ${inv.items[i]['qty']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _prices[i],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Unit price', isDense: true),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        _f(_notes, 'Notes on the invoice', lines: 2),
        Text('Shipping ${formatInr(inv.shipping)} and GST ${formatInr(inv.tax)} are taken from the order.',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : () => _save().then((ok) => ok && mounted ? _snack('Invoice saved') : null),
                child: const Text('Save'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _busy ? null : _download,
                child: Text(_busy ? 'Working...' : 'Download PDF'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
