import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/formatters.dart';
import '../../core/logging/log.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';
import '../orders/orders_screen.dart';

class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  String? _filter;

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Accept = the store confirms the order. The customer sees the tick.
  Future<void> _accept(AppOrder order) async {
    try {
      await ref.read(adminRepositoryProvider).updateOrder(
            id: order.id,
            status: 'confirmed',
            courier: order.courier,
            trackingNo: order.trackingNo,
          );
    } catch (e, s) {
      logError('accept order', e, s);
      if (mounted) _snack('Could not accept the order.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(ordersProvider);
    final all = async.asData?.value ?? const <AppOrder>[];
    final list = _filter == null ? all : all.where((o) => o.status == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: const Text('All'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null)),
                  ),
                  for (final s in AppOrder.statuses)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(orderStatusLabels[s] ?? s),
                        selected: _filter == s,
                        onSelected: (_) => setState(() => _filter = s),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: async.isLoading && all.isEmpty
                  ? const LoadingView()
                  : list.isEmpty
                      ? const EmptyView(title: 'No orders here')
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final o = list[i];
                            return Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                title: Text('#${o.id.substring(0, 8).toUpperCase()}  ·  ${orderStatusLabels[o.status] ?? o.status}'),
                                subtitle: Text('${formatDate(o.createdAt)}\n${formatInr(o.total)} · Cash on delivery'),
                                isThreeLine: true,
                                trailing: o.status == 'placed'
                                    ? FilledButton(onPressed: () => _accept(o), child: const Text('Accept'))
                                    : const Icon(Icons.edit_outlined),
                                onTap: () => _editOrder(o),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editOrder(AppOrder order) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _OrderEditSheet(order: order),
    );
  }
}

class _OrderEditSheet extends ConsumerStatefulWidget {
  const _OrderEditSheet({required this.order});

  final AppOrder order;

  @override
  ConsumerState<_OrderEditSheet> createState() => _OrderEditSheetState();
}

class _OrderEditSheetState extends ConsumerState<_OrderEditSheet> {
  late String _status = widget.order.status;
  late final _courier = TextEditingController(text: widget.order.courier);
  late final _tracking = TextEditingController(text: widget.order.trackingNo);
  bool _busy = false;

  @override
  void dispose() {
    _courier.dispose();
    _tracking.dispose();
    super.dispose();
  }

  /// Cancel needs a remark. The customer sees it, so they know why (for example, out of stock).
  Future<void> _cancelWithRemark() async {
    final remark = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: TextField(
          controller: remark,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Remark for the customer',
            hintText: 'Example: Item out of stock. Amount will not be charged.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep order')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, remark.text.trim()),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    remark.dispose();
    if (reason == null) return;
    if (reason.length < 5) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Write a remark of at least 5 characters.')));
      }
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).cancelOrderWithRemark(orderId: widget.order.id, reason: reason);
      if (mounted) Navigator.pop(context);
    } catch (e, s) {
      logError('admin cancel', e, s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not cancel the order.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_status == 'shipped' && _tracking.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the courier tracking number before marking shipped.')),
      );
      return;
    }
    setState(() => _busy = true);
    final repo = ref.read(adminRepositoryProvider);
    try {
      // Cancelling goes through the database function, which gives stock back.
      if (_status == 'cancelled' && widget.order.status != 'cancelled') {
        await _cancelWithRemark();
      } else {
        await repo.updateOrder(
          id: widget.order.id,
          status: _status,
          courier: _courier.text.trim(),
          trackingNo: _tracking.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e, s) {
      logError('update order', e, s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update the order.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final names = o.items.map((i) => '${i['name']} x ${i['qty']}').join('\n');
    String field(String k) => (o.address[k] ?? '').toString().trim();
    final addressText = [
      field('full_name'),
      'Phone: ${field('phone')}',
      [field('line1'), field('line2')].where((s) => s.isNotEmpty).join(', '),
      '${field('city')}, ${field('state')} - ${field('pin')}',
    ].join('\n');
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Order #${o.id.substring(0, 8).toUpperCase()}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(names),
            const SizedBox(height: 12),
            Text('Deliver to', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            SelectableText(o.address.isEmpty ? 'No address saved on this order.' : addressText),
            const SizedBox(height: 12),
            Text('Total ${formatInr(o.total)} · Cash on delivery'),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                for (final s in AppOrder.statuses)
                  DropdownMenuItem(value: s, child: Text(orderStatusLabels[s] ?? s)),
              ],
              onChanged: (v) => setState(() => _status = v ?? _status),
            ),
            const SizedBox(height: 12),
            TextField(controller: _courier, decoration: const InputDecoration(labelText: 'Courier')),
            const SizedBox(height: 12),
            TextField(controller: _tracking, decoration: const InputDecoration(labelText: 'Tracking number (required to ship)')),
            const SizedBox(height: 20),
            _CheckpointList(orderId: o.id),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Saving...' : 'Save'),
            ),
            if (o.status == 'placed' || o.status == 'confirmed' || o.status == 'packed') ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : _cancelWithRemark,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel order with remark'),
              ),
            ],
            if (o.status != 'placed' && o.status != 'cancelled') ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => context.push('/admin/invoice/${o.id}'),
                icon: const Icon(Icons.receipt_outlined),
                label: const Text('Invoice'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Checkpoints typed from the courier's updates. Shown to the customer in Track.
class _CheckpointList extends ConsumerStatefulWidget {
  const _CheckpointList({required this.orderId});

  final String orderId;

  @override
  ConsumerState<_CheckpointList> createState() => _CheckpointListState();
}

class _CheckpointListState extends ConsumerState<_CheckpointList> {
  late Future<List<ShipmentEvent>> _events = ref.read(adminRepositoryProvider).shipmentEvents(widget.orderId);

  void _reload() => setState(() => _events = ref.read(adminRepositoryProvider).shipmentEvents(widget.orderId));

  Future<void> _add() async {
    final location = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add checkpoint'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: location, decoration: const InputDecoration(labelText: 'Location (city)')),
            const SizedBox(height: 8),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'What happened')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    final loc = location.text.trim();
    final text = note.text.trim();
    location.dispose();
    note.dispose();
    if (ok != true || text.isEmpty) return;
    try {
      await ref.read(adminRepositoryProvider).addShipmentEvent(orderId: widget.orderId, location: loc, note: text);
      _reload();
    } catch (e, s) {
      logError('add checkpoint', e, s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not add the checkpoint.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Shipment checkpoints', style: theme.textTheme.titleMedium)),
            TextButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: const Text('Add')),
          ],
        ),
        FutureBuilder<List<ShipmentEvent>>(
          future: _events,
          builder: (context, snap) {
            final list = snap.data ?? const <ShipmentEvent>[];
            if (snap.connectionState != ConnectionState.done) return const LinearProgressIndicator();
            if (list.isEmpty) return Text('No checkpoints yet.', style: theme.textTheme.bodySmall);
            return Column(
              children: [
                for (final e in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(e.note),
                    subtitle: Text('${e.location.isEmpty ? 'Location not set' : e.location} · ${formatDate(e.eventAt)}'),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
