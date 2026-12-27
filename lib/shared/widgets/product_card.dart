import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/formatters.dart';
import '../../core/motion/press_scale.dart';
import '../../data/models/models.dart';
import '../../data/storage_urls.dart';
import 'net_image.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final image = product.images.isEmpty ? '' : storageUrl('product-images', product.images.first);

    return PressScale(
      onTap: () => context.push('/product/${product.id}'),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Hero(
                tag: 'product-${product.id}',
                child: NetImage(url: image, decodeWidth: 300),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (product.brand.isNotEmpty)
                      Text(product.brand, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(formatInr(product.price), style: theme.textTheme.titleMedium),
                    if (product.onSale)
                      Text(
                        formatInr(product.mrp),
                        style: theme.textTheme.bodySmall?.copyWith(decoration: TextDecoration.lineThrough, color: muted),
                      ),
                    Text(
                      product.inStock ? (product.lowStock ? 'Only ${product.stock} left' : 'In stock') : 'Out of stock',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: product.inStock ? theme.colorScheme.secondary : theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
