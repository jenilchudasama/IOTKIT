import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/responsive.dart';
import '../../core/motion/motion.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/states.dart';

/// Every saved kit, live. Hearts on product pages and here update the same list.
class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(wishlistProvider);
    final productsAsync = ref.watch(productsProvider);
    final ids = saved.asData?.value ?? const <String>{};
    final products = productsAsync.asData?.value ?? const <Product>[];
    final items = [for (final p in products) if (ids.contains(p.id)) p];
    final loading = (saved.isLoading || productsAsync.isLoading) && items.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('Wishlist (${ids.length})')),
      body: SafeArea(
        child: ContentWidth(
          child: loading
              ? const Padding(padding: EdgeInsets.all(16), child: ListSkeleton())
              : items.isEmpty
                  ? EmptyView(
                      title: 'No saved kits yet',
                      body: 'Tap the heart on a kit to keep it here.',
                      actionLabel: 'Browse kits',
                      onAction: () => context.go('/'),
                    )
                  : LayoutBuilder(
                      builder: (context, c) {
                        final w = c.maxWidth;
                        final cols = w < 600 ? 2 : (w < 900 ? 3 : 4);
                        const gap = 12.0;
                        final itemWidth = (w - 32 - gap * (cols - 1)) / cols;
                        final infoHeight = 150 * MediaQuery.textScalerOf(context).scale(14) / 14;
                        return GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisExtent: itemWidth + infoHeight,
                            mainAxisSpacing: gap,
                            crossAxisSpacing: gap,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, i) => FadeSlideIn(index: i, child: ProductCard(product: items[i])),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
