import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/formatters.dart';
import '../../core/layout/responsive.dart';
import '../../core/motion/motion.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);
    final items = async.asData?.value ?? const <AppNotification>[];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: ContentWidth(
          child: async.isLoading && items.isEmpty
              ? const LoadingView()
              : items.isEmpty
                  ? const EmptyView(title: 'No updates yet', body: 'Order updates from IOT KIT appear here.')
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final n = items[i];
                        return FadeSlideIn(
                          index: i,
                          child: Card(
                            child: InkWell(
                              onTap: n.read
                                  ? null
                                  : () => ref.read(orderRepositoryProvider).markNotificationRead(n.id),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: CircleAvatar(
                                        radius: 4,
                                        backgroundColor: n.read ? Colors.transparent : theme.colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(n.title, style: theme.textTheme.titleMedium),
                                          const SizedBox(height: 4),
                                          Text(n.body, style: theme.textTheme.bodyMedium),
                                          const SizedBox(height: 6),
                                          Text(formatDate(n.createdAt), style: theme.textTheme.bodySmall),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
