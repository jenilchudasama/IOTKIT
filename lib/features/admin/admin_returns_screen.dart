import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/formatters.dart';
import '../../core/logging/log.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';
import '../orders/orders_screen.dart';

class AdminReturnsScreen extends ConsumerWidget {
  const AdminReturnsScreen({super.key});

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openEvidence(BuildContext context, WidgetRef ref, ReturnRequest r) async {
    final repo = ref.read(returnsRepositoryProvider);
    try {
      final files = [...r.photoPaths, r.videoPath];
      for (final f in files) {
        final url = await repo.signedUrl(f);
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      }
    } catch (e, s) {
      logError('open evidence', e, s);
      if (context.mounted) _snack(context, 'Could not open the evidence.');
    }
  }

  Future<void> _review(BuildContext context, WidgetRef ref, ReturnRequest r, String status) async {
    final controller = TextEditingController(text: r.adminNote);
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(status == 'approved'
            ? 'Approve report'
            : status == 'rejected'
                ? 'Reject report'
                : 'Mark resolved'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Note for the customer (replacement or refund method, or reason)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (note == null) return;
    try {
      await ref.read(returnsRepositoryProvider).review(id: r.id, status: status, note: note);
    } catch (e, s) {
      logError('review return', e, s);
      if (context.mounted) _snack(context, 'Could not save the decision.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(returnRequestsProvider);
    final items = async.asData?.value ?? const <ReturnRequest>[];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Incorrect product reports')),
      body: SafeArea(
        child: async.isLoading && items.isEmpty
            ? const LoadingView()
            : items.isEmpty
                ? const EmptyView(title: 'No reports', body: 'Customer reports appear here.')
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final r = items[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Order #${r.orderId.substring(0, 8).toUpperCase()}', style: theme.textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text(formatDate(r.createdAt), style: theme.textTheme.bodySmall),
                              const SizedBox(height: 8),
                              Text(r.reason, style: theme.textTheme.bodyMedium),
                              const SizedBox(height: 4),
                              Text(
                                '${r.photoPaths.length} photo(s) and 1 video. Status: ${returnStatusLabels[r.status] ?? r.status}',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(onPressed: () => _openEvidence(context, ref, r), child: const Text('Open evidence')),
                                  FilledButton(onPressed: () => _review(context, ref, r, 'approved'), child: const Text('Approve')),
                                  OutlinedButton(onPressed: () => _review(context, ref, r, 'rejected'), child: const Text('Reject')),
                                  OutlinedButton(onPressed: () => _review(context, ref, r, 'resolved'), child: const Text('Resolved')),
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
