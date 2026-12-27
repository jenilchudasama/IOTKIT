import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/logging/log.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/storage_urls.dart';
import '../../shared/widgets/net_image.dart';
import '../../shared/widgets/states.dart';

class AdminBannersScreen extends ConsumerStatefulWidget {
  const AdminBannersScreen({super.key});

  @override
  ConsumerState<AdminBannersScreen> createState() => _AdminBannersScreenState();
}

class _AdminBannersScreenState extends ConsumerState<AdminBannersScreen> {
  bool _busy = false;

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addBanner() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final title = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Banner title'),
          content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Title')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
          ],
        );
      },
    );
    if (title == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      final bytes = await repo.compressToWebp(file.path) ?? await file.readAsBytes();
      final path = await repo.uploadImage(bucket: AdminRepository.bannerBucket, bytes: bytes, folder: 'banners');
      final count = ref.read(bannersProvider).asData?.value.length ?? 0;
      await repo.saveBanner(imagePath: path, title: title, sortOrder: count + 1, isActive: true);
    } catch (e, s) {
      logError('add banner', e, s);
      if (mounted) _snack('Could not add the banner.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(bannersProvider);
    final items = async.asData?.value ?? const <PromoBanner>[];
    final theme = Theme.of(context);
    final repo = ref.read(adminRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Banners')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _addBanner,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: Text(_busy ? 'Uploading...' : 'Add banner'),
      ),
      body: SafeArea(
        child: async.isLoading && items.isEmpty
            ? const LoadingView()
            : items.isEmpty
                ? const EmptyView(title: 'No banners', body: 'Banners appear at the top of the shop.')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final b = items[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: NetImage(url: storageUrl('banners', b.imagePath), width: double.infinity, height: 140, decodeWidth: 640),
                              ),
                              const SizedBox(height: 8),
                              Text(b.title.isEmpty ? 'Untitled' : b.title, style: theme.textTheme.titleMedium),
                              Row(
                                children: [
                                  const Expanded(child: Text('Shown in shop', overflow: TextOverflow.ellipsis)),
                                  Switch(
                                    value: b.isActive,
                                    onChanged: (v) => repo.saveBanner(
                                      id: b.id,
                                      imagePath: b.imagePath,
                                      title: b.title,
                                      sortOrder: b.sortOrder,
                                      isActive: v,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Delete',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => repo.deleteBanner(b.id),
                                  ),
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
