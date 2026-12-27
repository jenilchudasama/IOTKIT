import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/formatters.dart';
import '../../core/layout/responsive.dart';
import '../../core/logging/log.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';
import 'report_sheet.dart';

const orderStatusLabels = {
  'placed': 'Waiting for confirmation',
  'confirmed': 'Confirmed',
  'packed': 'Packed',
  'shipped': 'Shipped',
  'delivered': 'Delivered',
  'cancelled': 'Cancelled',
};

const returnStatusLabels = {
  'submitted': 'Report under review',
  'approved': 'Approved. Replacement or refund on the way',
  'rejected': 'Not approved',
  'resolved': 'Resolved',
};

const _timelineSteps = ['placed', 'confirmed', 'packed', 'shipped', 'delivered'];
const _timelineLabels = {
  'placed': 'Placed',
  'confirmed': 'Confirmed',
  'packed': 'Packed',
  'shipped': 'Shipped',
  'delivered': 'Delivered',
};

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ordersProvider);
    final orders = async.asData?.value ?? const <AppOrder>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          IconButton(
            tooltip: 'Track shipment',
            icon: const Icon(Icons.local_shipping_outlined),
            onPressed: () => context.push('/track'),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ContentWidth(
          child: async.isLoading && orders.isEmpty
              ? const ListSkeleton()
              : orders.isEmpty
                  ? EmptyView(
                      title: 'No orders yet',
                      body: 'Orders you place appear here and update live.',
                      actionLabel: 'Browse kits',
                      onAction: () => context.go('/'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => FadeSlideIn(index: i, child: OrderCard(order: orders[i])),
                    ),
        ),
      ),
    );
  }
}

class OrderCard extends ConsumerWidget {
  const OrderCard({super.key, required this.order});

  final AppOrder order;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text('The items go back to stock. Cancellation is possible only before the store confirms the order.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep order')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel order')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(orderRepositoryProvider).cancelOrder(order.id);
    } catch (e, s) {
      logError('cancel order', e, s);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This order can no longer be cancelled.')),
        );
      }
    }
  }

  void _report(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportSheet(orderId: order.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final names = order.items.map((i) => '${i['name']} x ${i['qty']}').join(', ');
    final cancelled = order.status == 'cancelled';
    final returns = ref.watch(returnRequestsProvider).asData?.value ?? const <ReturnRequest>[];
    ReturnRequest? report;
    for (final r in returns) {
      if (r.orderId == order.id) report = r;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${order.id.substring(0, 8).toUpperCase()}',
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    orderStatusLabels[order.status] ?? order.status,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cancelled ? theme.colorScheme.error : theme.colorScheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(formatDate(order.createdAt), style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            const SizedBox(height: 14),
            if (!cancelled) OrderTimeline(status: order.status),
            if (cancelled && order.cancelReason.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('Reason from IOT KIT: ${order.cancelReason}', style: theme.textTheme.bodyMedium),
              ),
            ],
            const SizedBox(height: 14),
            Text(names, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text('Cash on delivery', style: theme.textTheme.bodySmall)),
                Text(formatInr(order.total), style: theme.textTheme.titleMedium),
              ],
            ),
            if (order.trackingNo.isNotEmpty) ...[
              const SizedBox(height: 12),
              _TrackingBox(courier: order.courier, trackingNo: order.trackingNo),
            ],
            if (order.status == 'placed') ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => _cancel(context, ref), child: const Text('Cancel order')),
            ],
            if (report != null) ...[
              const SizedBox(height: 12),
              Text(
                'Incorrect product report: ${returnStatusLabels[report.status] ?? report.status}',
                style: theme.textTheme.bodyMedium,
              ),
              if (report.adminNote.isNotEmpty) Text(report.adminNote, style: theme.textTheme.bodySmall),
            ] else if (order.status == 'delivered' && order.canReport) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _report(context),
                child: const Text('Report incorrect product'),
              ),
              const SizedBox(height: 4),
              Text(
                'Within 48 hours of delivery. Photos and unboxing video required.',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackingBox extends StatelessWidget {
  const _TrackingBox({required this.courier, required this.trackingNo});

  final String courier;
  final String trackingNo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: AppGradients.lagoon,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            courier.isEmpty ? 'Shipment' : courier,
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  trackingNo,
                  style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: 'Copy tracking number',
                color: Colors.white,
                icon: const Icon(Icons.copy_outlined),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: trackingNo));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tracking number copied')));
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.teal),
              onPressed: () => context.push('/track?no=${Uri.encodeQueryComponent(trackingNo)}'),
              child: const Text('Track shipment'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress track. A truck glides to the current step and the line fills behind it.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reached = _timelineSteps.indexOf(status).clamp(0, _timelineSteps.length - 1);
    final done = AppColors.coral;
    final todo = theme.colorScheme.onSurface.withValues(alpha: 0.18);
    const trackTop = 22.0;
    const truck = 26.0;

    return LayoutBuilder(
      builder: (context, c) {
        final colW = c.maxWidth / _timelineSteps.length;
        double centerX(int i) => colW * (i + 0.5);
        final truckX = centerX(reached);

        return Column(
          children: [
            SizedBox(
              height: 52,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: trackTop,
                    left: centerX(0),
                    right: c.maxWidth - centerX(_timelineSteps.length - 1),
                    child: Container(height: 3, decoration: BoxDecoration(color: todo, borderRadius: BorderRadius.circular(2))),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    top: trackTop,
                    left: centerX(0),
                    width: (truckX - centerX(0)).clamp(0, double.infinity),
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: AppGradients.sunrise, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  for (var i = 0; i < _timelineSteps.length; i++)
                    Positioned(
                      top: trackTop - 5,
                      left: centerX(i) - 6,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: i <= reached ? done : theme.colorScheme.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: i <= reached ? done : todo, width: 2),
                        ),
                      ),
                    ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    top: 0,
                    left: truckX - truck / 2,
                    child: Container(
                      width: truck,
                      height: truck,
                      decoration: BoxDecoration(
                        gradient: AppGradients.sunrise,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: [BoxShadow(color: done.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: const Icon(Icons.local_shipping, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < _timelineSteps.length; i++)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _timelineLabels[_timelineSteps[i]] ?? '',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: i <= reached ? null : theme.colorScheme.onSurface.withValues(alpha: 0.45),
                          fontWeight: i == reached ? FontWeight.w700 : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
