import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/formatters.dart';
import '../../core/logging/log.dart';
import '../../core/motion/motion.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../shared/widgets/states.dart';

const categoryLevels = {'easy': 'Easy', 'moderate': 'Moderate', 'pro': 'Pro'};

class AdminCategoriesScreen extends ConsumerWidget {
  const AdminCategoriesScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, {Category? existing}) async {
    final result = await showDialog<({String name, String level})>(
      context: context,
      builder: (_) => _CategoryDialog(existing: existing),
    );
    if (result == null) return;
    try {
      final count = ref.read(categoriesProvider).asData?.value.length ?? 0;
      final slug = slugify(result.name);
      await ref.read(adminRepositoryProvider).saveCategory(
            id: existing?.id,
            name: result.name,
            slug: slug.isEmpty ? 'category-${DateTime.now().millisecondsSinceEpoch}' : slug,
            sortOrder: existing?.sortOrder ?? count + 1,
            isActive: existing?.isActive ?? true,
            level: result.level,
          );
    } catch (e, s) {
      logError('save category', e, s);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save the category.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(categoriesProvider);
    final items = async.asData?.value ?? const <Category>[];
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),
      body: SafeArea(
        child: async.isLoading && items.isEmpty
            ? const LoadingView()
            : items.isEmpty
                ? const EmptyView(title: 'No categories', body: 'Add categories so customers can browse by type.')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final c = items[i];
                      return FadeSlideIn(
                        index: i,
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(
                              '${categoryLevels[c.level] ?? 'Easy'}  ·  ${c.isActive ? 'Shown in shop' : 'Hidden'}',
                              style: theme.textTheme.bodySmall,
                            ),
                            onTap: () => _edit(context, ref, existing: c),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: c.isActive,
                                  onChanged: (v) => ref.read(adminRepositoryProvider).saveCategory(
                                        id: c.id,
                                        name: c.name,
                                        slug: c.slug,
                                        sortOrder: c.sortOrder,
                                        isActive: v,
                                        level: c.level,
                                      ),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => ref.read(adminRepositoryProvider).deleteCategory(c.id),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.existing});

  final Category? existing;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late String _level = widget.existing?.level ?? 'easy';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New category' : 'Edit category'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Category name'),
          ),
          const SizedBox(height: 16),
          Text('Level', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [for (final e in categoryLevels.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {_level},
            onSelectionChanged: (s) => setState(() => _level = s.first),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, (name: name, level: _level));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
