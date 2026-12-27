import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/formatters.dart';
import '../../core/layout/responsive.dart';
import '../../core/logging/log.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/states.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../orders/orders_screen.dart';

/// Enter a tracking number to see where the shipment is. Works only for the
/// signed-in customer's own shipments; the database checks ownership.
class TrackScreen extends ConsumerStatefulWidget {
  const TrackScreen({super.key, this.initialNumber = ''});

  final String initialNumber;

  @override
  ConsumerState<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends ConsumerState<TrackScreen> {
  late final _controller = TextEditingController(text: widget.initialNumber);
  bool _busy = false;
  bool _searched = false;
  TrackingResult? _result;

  @override
  void initState() {
    super.initState();
    if (widget.initialNumber.isNotEmpty) _search();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final no = _controller.text.trim();
    if (no.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _searched = true;
    });
    try {
      final r = await ref.read(orderRepositoryProvider).trackOrder(no);
      if (mounted) setState(() => _result = r);
    } catch (e, s) {
      logError('track shipment', e, s);
      if (mounted) setState(() => _result = null);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Track shipment')),
      body: SafeArea(
        child: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  labelText: 'Tracking number',
                  hintText: 'From your order',
                  suffixIcon: IconButton(
                    tooltip: 'Track',
                    icon: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.arrow_forward),
                    onPressed: _busy ? null : _search,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_searched && !_busy && _result == null)
                const EmptyView(
                  title: 'Not found',
                  body: 'Check the tracking number on your order. Only your own shipments can be tracked.',
                ),
              if (_result != null) ...[
                FadeSlideIn(index: 0, child: _Summary(result: _result!)),
                const SizedBox(height: 20),
                Text('Journey', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                if (_result!.events.isEmpty)
                  Text(
                    'Checkpoints appear here as the courier scans the parcel.',
                    style: theme.textTheme.bodyMedium,
                  )
                else
                  for (var i = 0; i < _result!.events.length; i++)
                    FadeSlideIn(index: i + 1, child: _EventRow(event: _result!.events[i], latest: i == 0, last: i == _result!.events.length - 1)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.result});

  final TrackingResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: AppGradients.sunrise, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result.courier.isEmpty ? 'Courier' : result.courier,
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: 4),
          Text(
            orderStatusLabels[result.status] ?? result.status,
            style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Tracking ${result.trackingNo}',
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.latest, required this.last});

  final ShipmentEvent event;
  final bool latest;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = latest ? AppColors.coral : theme.colorScheme.onSurface.withValues(alpha: 0.35);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                if (!last) Expanded(child: Container(width: 2, color: theme.dividerColor)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.note, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: latest ? FontWeight.w700 : null)),
                  const SizedBox(height: 2),
                  Text(
                    '${event.location.isEmpty ? 'Location not set' : event.location} · ${formatDate(event.eventAt)}',
                    style: theme.textTheme.bodySmall,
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
