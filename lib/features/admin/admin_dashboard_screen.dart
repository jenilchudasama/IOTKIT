import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../core/config/formatters.dart';
import '../../core/layout/responsive.dart';
import '../../core/logging/log.dart';
import '../../core/pdf/documents.dart';
import '../../core/motion/motion.dart';
import '../../core/motion/press_scale.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  /// Sales report for the current month, as a PDF the admin can save or share.
  Future<void> _monthlyReport(BuildContext context, List<AppOrder> orders) async {
    final now = DateTime.now();
    final month = orders
        .where((o) => o.createdAt.toLocal().year == now.year && o.createdAt.toLocal().month == now.month)
        .toList();
    try {
      final bytes = await buildMonthlyReportPdf(month: now, orders: month);
      final mm = now.month.toString().padLeft(2, '0');
      await Printing.sharePdf(bytes: bytes, filename: 'IOT-KIT-sales-${now.year}-$mm.pdf');
    } catch (e, s) {
      logError('monthly report', e, s);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not create the report.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider).asData?.value ?? const <Product>[];
    final orders = ref.watch(ordersProvider).asData?.value ?? const <AppOrder>[];
    final theme = Theme.of(context);

    final now = DateTime.now();
    bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    final live = orders.where((o) => o.status != 'cancelled');
    final todayOrders = live.where((o) => isSameDay(o.createdAt.toLocal(), now)).toList();
    final monthRevenue = live
        .where((o) => o.createdAt.toLocal().year == now.year && o.createdAt.toLocal().month == now.month)
        .fold<double>(0, (sum, o) => sum + o.total);
    final todayRevenue = todayOrders.fold<double>(0, (sum, o) => sum + o.total);
    final lowStock = products.where((p) => p.lowStock).toList();

    final metrics = [
      _MetricData('Products', '${products.length}', AppGradients.lagoon, Icons.inventory_2_outlined),
      _MetricData('Orders today', '${todayOrders.length}', AppGradients.sunrise, Icons.receipt_long_outlined),
      _MetricData('Revenue today', formatInr(todayRevenue), AppGradients.meadow, Icons.payments_outlined),
      _MetricData('Revenue this month', formatInr(monthRevenue), AppGradients.blush, Icons.trending_up, () => _monthlyReport(context, orders)),
    ];

    final links = [
      _LinkData('Products', Icons.inventory_2_outlined, AppGradients.lagoon, '/admin/products'),
      _LinkData('Orders', Icons.receipt_long_outlined, AppGradients.sunrise, '/admin/orders'),
      _LinkData('Incorrect product reports', Icons.assignment_return_outlined, AppGradients.blush, '/admin/returns'),
      _LinkData('Categories', Icons.category_outlined, AppGradients.meadow, '/admin/categories'),
      _LinkData('Banners', Icons.view_carousel_outlined, AppGradients.sunrise, '/admin/banners'),
      _LinkData('Store settings', Icons.settings_outlined, AppGradients.lagoon, '/admin/settings'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(accountRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FadeSlideIn(index: 0, child: _Header(lowStock: lowStock.length)),
              const SizedBox(height: 20),
              FadeSlideIn(
                index: 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 12.0;
                    final cols = gridColumns(constraints.maxWidth);
                    final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final m in metrics)
                          SizedBox(
                            width: w,
                            child: m.onTap == null ? _Metric(data: m) : PressScale(onTap: m.onTap!, child: _Metric(data: m)),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 28),
              Text('Manage', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              for (var i = 0; i < links.length; i++)
                FadeSlideIn(
                  index: i + 2,
                  child: _LinkTile(data: links[i]),
                ),
              const SizedBox(height: 28),
              Text('Low stock, under 5 units', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              if (lowStock.isEmpty)
                const EmptyView(title: 'Stock is healthy', body: 'Products under 5 units appear here.')
              else
                for (final p in lowStock)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Text('${p.stock} left', style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600)),
                      onTap: () => context.push('/admin/products/${p.id}'),
                    ),
                  ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.lowStock});

  final int lowStock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppGradients.sunrise,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Store overview', style: theme.textTheme.titleLarge?.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  lowStock == 0 ? 'Everything is in stock' : '$lowStock products need restocking',
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.insights, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _MetricData {
  const _MetricData(this.label, this.value, this.gradient, this.icon, [this.onTap]);

  final String label;
  final String value;
  final Gradient gradient;
  final IconData icon;
  final VoidCallback? onTap;
}

class _Metric extends StatelessWidget {
  const _Metric({required this.data});

  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Intrinsic height: the card grows with its text instead of clipping it.
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(gradient: data.gradient, borderRadius: BorderRadius.circular(10)),
            child: Icon(data.icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(data.label, style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(data.value, style: theme.textTheme.titleLarge),
          ),
        ],
      ),
    );
  }
}

class _LinkData {
  const _LinkData(this.title, this.icon, this.gradient, this.route);

  final String title;
  final IconData icon;
  final Gradient gradient;
  final String route;
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.data});

  final _LinkData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: PressScale(
          onTap: () => context.push(data.route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(gradient: data.gradient, borderRadius: BorderRadius.circular(12)),
                  child: Icon(data.icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    data.title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
