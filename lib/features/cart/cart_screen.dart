import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/formatters.dart';
import '../../core/glass/glass_panel.dart';
import '../../core/logging/log.dart';
import '../../core/motion/motion.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/storage_urls.dart';
import '../../shared/widgets/net_image.dart';
import '../../shared/widgets/states.dart';

/// A cart row joined with its product. Unavailable products are skipped.
class CartLineView {
  const CartLineView(this.product, this.qty);

  final Product product;
  final int qty;

  double get lineTotal => product.price * qty;
}

List<CartLineView> buildCartLines(List<CartRow> rows, List<Product> products) {
  final byId = {for (final p in products) p.id: p};
  final lines = <CartLineView>[];
  for (final r in rows) {
    final p = byId[r.productId];
    if (p != null && p.isActive) lines.add(CartLineView(p, r.qty));
  }
  return lines;
}

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rowsAsync = ref.watch(cartRowsProvider);
    final products = ref.watch(productsProvider).asData?.value ?? const <Product>[];
    final lines = buildCartLines(rowsAsync.asData?.value ?? const [], products);
    final subtotal = lines.fold<double>(0, (sum, l) => sum + l.lineTotal);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: SafeArea(
        bottom: false,
        child: rowsAsync.isLoading && lines.isEmpty
            ? const ListSkeleton()
            : lines.isEmpty
                ? EmptyView(
                    title: 'Your cart is empty',
                    body: 'Add a kit from the shop to get started.',
                    actionLabel: 'Browse kits',
                    onAction: () => context.go('/'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    itemCount: lines.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => FadeSlideIn(
                      index: i,
                      child: _CartTile(line: lines[i]),
                    ),
                  ),
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: GlassPanel(
                  radius: 20,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text('Subtotal', style: theme.textTheme.bodyMedium),
                          const Spacer(),
                          Text(formatInr(subtotal), style: theme.textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'GST and shipping are confirmed at payment.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => context.push('/checkout'),
                          child: const Text('Checkout'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _CartTile extends ConsumerWidget {
  const _CartTile({required this.line});

  final CartLineView line;

  Future<void> _setQty(BuildContext context, WidgetRef ref, int qty) async {
    try {
      await ref.read(cartRepositoryProvider).setQty(line.product.id, qty);
    } catch (e, s) {
      logError('set cart qty', e, s);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update the cart.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = line.product;
    final theme = Theme.of(context);
    final image = p.images.isEmpty ? '' : storageUrl('product-images', p.images.first);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: NetImage(url: image, width: 84, height: 84, decodeWidth: 168),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(formatInr(p.price), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Decrease',
                        onPressed: () => _setQty(context, ref, line.qty - 1),
                        icon: const Icon(Icons.remove),
                      ),
                      Text('${line.qty}', style: theme.textTheme.titleMedium),
                      IconButton(
                        tooltip: 'Increase',
                        onPressed: line.qty >= 20 || line.qty >= p.stock
                            ? null
                            : () => _setQty(context, ref, line.qty + 1),
                        icon: const Icon(Icons.add),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Remove',
                        onPressed: () => _setQty(context, ref, 0),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
