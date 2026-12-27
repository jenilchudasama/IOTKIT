import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/formatters.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/storage_urls.dart';
import '../../shared/widgets/net_image.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/states.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String? _categoryId;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Product p) {
    if (_categoryId != null && p.categoryId != _categoryId) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return p.name.toLowerCase().contains(q) || p.brand.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final products = productsAsync.asData?.value ?? const <Product>[];
    final categories = ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final banners = (ref.watch(bannersProvider).asData?.value ?? const <PromoBanner>[])
        .where((b) => b.isActive)
        .toList();
    final settings = ref.watch(settingsProvider).asData?.value ?? StoreSettings.defaults;
    final visible = products.where(_matches).toList();
    final loading = productsAsync.isLoading && products.isEmpty;
    final theme = Theme.of(context);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sentenceCase(settings.storeName),
                    style: theme.textTheme.headlineMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _search,
                    decoration: const InputDecoration(
                      hintText: 'Search kits',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                  if (settings.announcement.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(settings.announcement, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (banners.isNotEmpty)
            SliverToBoxAdapter(child: _BannerStrip(banners: banners)),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _categoryId == null,
                      onSelected: (_) => setState(() => _categoryId = null),
                    ),
                  ),
                  for (final c in categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(sentenceCase(c.name)),
                        selected: _categoryId == c.id,
                        onSelected: (_) => setState(() => _categoryId = c.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (productsAsync.hasError && products.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorView(
                message: 'Could not load products.',
                onRetry: () => ref.invalidate(productsProvider),
              ),
            )
          else if (visible.isEmpty && !loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(title: 'No products found', body: 'Try another search or category.'),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  const gap = 12.0;
                  final w = constraints.crossAxisExtent;
                  final cols = w < 600 ? 2 : (w < 900 ? 3 : 4);
                  final itemWidth = (w - gap * (cols - 1)) / cols;
                  // Image is square; the info block grows with the text scale.
                  final infoHeight = 180 * MediaQuery.textScalerOf(context).scale(14) / 14;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisExtent: itemWidth + infoHeight,
                      mainAxisSpacing: gap,
                      crossAxisSpacing: gap,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => loading
                          ? const ProductCardSkeleton()
                          : FadeSlideIn(index: i, child: ProductCard(product: visible[i])),
                      childCount: loading ? 6 : visible.length,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _BannerStrip extends StatefulWidget {
  const _BannerStrip({required this.banners});

  final List<PromoBanner> banners;

  @override
  State<_BannerStrip> createState() => _BannerStripState();
}

class _BannerStripState extends State<_BannerStrip> {
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          // Ambient light: a soft copper glow under the hero.
          Positioned(
            left: -40,
            right: -40,
            bottom: -60,
            height: 120,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(colors: [AppColors.coral.withValues(alpha: 0.28), AppColors.coral.withValues(alpha: 0)]),
              ),
            ),
          ),
          PageView.builder(
            controller: _controller,
            itemCount: widget.banners.length,
            itemBuilder: (context, i) {
              final b = widget.banners[i];
              // Full-bleed image with the title on a frosted glass strip at the bottom.
              return Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(url: storageUrl('banners', b.imagePath), width: double.infinity, decodeWidth: 960),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          color: theme.colorScheme.surface.withValues(alpha: 0.72),
                          child: Text(b.title, style: theme.textTheme.titleLarge),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

