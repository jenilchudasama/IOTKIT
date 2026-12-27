import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/formatters.dart';
import '../../core/glass/glass_panel.dart';
import '../../core/logging/log.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/storage_urls.dart';
import '../../shared/widgets/image_viewer.dart';
import '../../shared/widgets/net_image.dart';
import '../../shared/widgets/states.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  bool _added = false;
  Timer? _addedTimer;

  @override
  void dispose() {
    _addedTimer?.cancel();
    super.dispose();
  }

  Product? _find(List<Product> list) {
    for (final p in list) {
      if (p.id == widget.productId) return p;
    }
    return null;
  }

  Future<void> _addToCart() async {
    try {
      await ref.read(cartRepositoryProvider).add(widget.productId);
      if (!mounted) return;
      setState(() => _added = true);
      _addedTimer?.cancel();
      _addedTimer = Timer(const Duration(milliseconds: 1400), () {
        if (mounted) setState(() => _added = false);
      });
    } catch (e, s) {
      logError('add to cart', e, s);
      if (mounted) _snack('Could not add to cart. Sign in and try again.');
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final product = _find(productsAsync.asData?.value ?? const []);
    final wishlist = ref.watch(wishlistProvider).asData?.value ?? const <String>{};
    final theme = Theme.of(context);

    if (product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: productsAsync.isLoading
            ? const LoadingView()
            : const EmptyView(title: 'This product is not available'),
      );
    }

    final saved = wishlist.contains(product.id);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.7);

    return Scaffold(
      appBar: AppBar(
        actions: [
          ValueListenableBuilder<Map<String, bool>>(
            valueListenable: ref.watch(wishlistOverridesProvider),
            builder: (context, overrides, _) {
              final shown = overrides[product.id] ?? saved;
              return IconButton(
                tooltip: shown ? 'Remove from wishlist' : 'Save to wishlist',
                icon: Icon(shown ? Icons.favorite : Icons.favorite_border),
                onPressed: () => _toggleWishlist(context, ref, product.id, saved),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          SizedBox(
            height: 320,
            child: PageView.builder(
              itemCount: product.images.isEmpty ? 1 : product.images.length,
              itemBuilder: (context, i) {
                final url = product.images.isEmpty ? '' : storageUrl('product-images', product.images[i]);
                final image = NetImage(url: url, width: double.infinity, decodeWidth: 800);
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: () => openImageViewer(context, paths: product.images, initial: i),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: i == 0 ? Hero(tag: 'product-${product.id}', child: image) : image,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (product.brand.isNotEmpty) Text(product.brand, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                const SizedBox(height: 4),
                Text(product.name, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(formatInr(product.price), style: theme.textTheme.headlineMedium),
                    const SizedBox(width: 8),
                    if (product.onSale)
                      Text(
                        formatInr(product.mrp),
                        style: theme.textTheme.bodyMedium?.copyWith(decoration: TextDecoration.lineThrough, color: muted),
                      ),
                  ],
                ),
                Text(
                  'Includes GST at ${product.gstPercent.toStringAsFixed(product.gstPercent % 1 == 0 ? 0 : 2)}%',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
                const SizedBox(height: 8),
                Text(
                  product.inStock
                      ? (product.lowStock ? 'Only ${product.stock} left' : 'In stock')
                      : 'Out of stock',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: product.inStock ? theme.colorScheme.secondary : theme.colorScheme.error,
                  ),
                ),
                if (product.shortDesc.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(product.shortDesc, style: theme.textTheme.bodyLarge),
                ],
                if (product.specs.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('Specifications', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final s in product.specs)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.dividerColor))),
                      child: Row(
                        children: [
                          Expanded(flex: 2, child: Text(s.key, style: theme.textTheme.bodyMedium?.copyWith(color: muted))),
                          Expanded(flex: 3, child: Text(s.value, style: theme.textTheme.bodyMedium)),
                        ],
                      ),
                    ),
                ],
                if (product.includes.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('What is in the box', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final item in product.includes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item)),
                        ],
                      ),
                    ),
                ],
                if (product.longDesc.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('Details', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(product.longDesc, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassPanel(
            radius: 20,
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: product.inStock && !_added ? _addToCart : null,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _added
                    ? const Row(
                        key: ValueKey('added'),
                        mainAxisSize: MainAxisSize.min,
                        children: [Icon(Icons.check), SizedBox(width: 8), Text('Added to cart')],
                      )
                    : Text(
                        product.inStock ? 'Add to cart' : 'Out of stock',
                        key: const ValueKey('add'),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Flips the heart at once. The server write must finish within 8 seconds;
/// if it fails or times out, the heart goes back and a message appears.
Future<void> _toggleWishlist(BuildContext context, WidgetRef ref, String productId, bool saved) async {
  final overrides = ref.read(wishlistOverridesProvider);
  overrides.value = {...overrides.value, productId: !saved};
  try {
    await ref
        .read(cartRepositoryProvider)
        .toggleWishlist(productId, isSaved: saved)
        .timeout(const Duration(seconds: 8));
    overrides.value = Map.of(overrides.value)..remove(productId);
  } catch (e, s) {
    logError('wishlist', e, s);
    overrides.value = Map.of(overrides.value)..remove(productId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save. Check your connection or sign in, then try again.")),
      );
    }
  }
}
