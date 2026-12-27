import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/formatters.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/storage_urls.dart';
import '../../shared/widgets/net_image.dart';
import '../../shared/widgets/states.dart';

class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productsProvider);
    final all = async.asData?.value ?? const <Product>[];
    final q = _query.toLowerCase();
    final list = all.where((p) => q.isEmpty || p.name.toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/products/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Search products', prefixIcon: Icon(Icons.search)),
                onChanged: (v) => setState(() => _query = v.trim()),
              ),
            ),
            Expanded(
              child: async.isLoading && all.isEmpty
                  ? const LoadingView()
                  : list.isEmpty
                      ? const EmptyView(title: 'No products', body: 'Tap Add product to create the first one.')
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                          itemCount: list.length,
                          itemBuilder: (context, i) => _AdminProductTile(product: list[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminProductTile extends StatelessWidget {
  const _AdminProductTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = product.images.isEmpty ? '' : storageUrl('product-images', product.images.first);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: NetImage(url: image, width: 56, height: 56, decodeWidth: 112),
        ),
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(formatInr(product.price)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('Stock ${product.stock}', style: theme.textTheme.bodySmall?.copyWith(
                  color: product.lowStock ? theme.colorScheme.error : null,
                )),
            Text(product.isActive ? 'Live' : 'Hidden', style: theme.textTheme.bodySmall),
          ],
        ),
        onTap: () => context.push('/admin/products/${product.id}'),
      ),
    );
  }
}
