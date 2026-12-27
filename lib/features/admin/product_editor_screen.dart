import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/formatters.dart';
import '../../core/logging/log.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/storage_urls.dart';
import '../../shared/widgets/net_image.dart';

/// Every product detail is typed here by the owner. Specs and includes are
/// one item per line. Tags are comma separated.
class ProductEditorScreen extends ConsumerStatefulWidget {
  const ProductEditorScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends ConsumerState<ProductEditorScreen> {
  bool get _isNew => widget.productId == 'new';
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _slug = TextEditingController();
  final _brand = TextEditingController();
  final _shortDesc = TextEditingController();
  final _longDesc = TextEditingController();
  final _mrp = TextEditingController();
  final _price = TextEditingController();
  final _gst = TextEditingController(text: '18');
  final _stock = TextEditingController(text: '0');
  final _includes = TextEditingController();
  final _specs = TextEditingController();

  String? _categoryId;
  bool _featured = false;
  bool _active = true;
  List<String> _images = [];
  bool _initialised = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name, _slug, _brand, _shortDesc, _longDesc, _mrp, _price, _gst, _stock,
      _includes, _specs,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Product p) {
    _name.text = p.name;
    _slug.text = p.slug;
    _brand.text = p.brand;
    _shortDesc.text = p.shortDesc;
    _longDesc.text = p.longDesc;
    _mrp.text = _plain(p.mrp);
    _price.text = _plain(p.price);
    _gst.text = _plain(p.gstPercent);
    _stock.text = '${p.stock}';
    _includes.text = p.includes.join('\n');
    _specs.text = p.specs.map((s) => '${s.key}: ${s.value}').join('\n');
    _categoryId = p.categoryId;
    _featured = p.isFeatured;
    _active = p.isActive;
    _images = List<String>.from(p.images);
  }

  String _plain(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  List<Map<String, String>> _parseSpecs(String text) {
    final out = <Map<String, String>>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final idx = line.indexOf(':');
      if (idx <= 0) {
        out.add({'key': line, 'value': ''});
      } else {
        out.add({'key': line.substring(0, idx).trim(), 'value': line.substring(idx + 1).trim()});
      }
    }
    return out;
  }

  List<String> _lines(String text) => text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();


  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();
    if (picked.isEmpty) return;
    final repo = ref.read(adminRepositoryProvider);
    setState(() => _busy = true);
    try {
      for (final file in picked) {
        final compressed = await repo.compressToWebp(file.path);
        final bytes = compressed ?? await file.readAsBytes();
        final path = await repo.uploadImage(bucket: AdminRepository.productBucket, bytes: bytes, folder: 'products');
        if (mounted) setState(() => _images = [..._images, path]);
      }
    } catch (e, s) {
      logError('upload product image', e, s);
      if (mounted) _snack('Image upload failed. Check your connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final price = double.parse(_price.text.trim());
    final mrp = double.tryParse(_mrp.text.trim()) ?? price;
    if (mrp < price) {
      _snack('MRP must be the same or higher than the selling price.');
      return;
    }
    final slug = _slug.text.trim().isEmpty ? slugify(_name.text) : slugify(_slug.text);
    final values = <String, dynamic>{
      'name': _name.text.trim(),
      'slug': slug,
      'category_id': _categoryId,
      'brand': _brand.text.trim(),
      'short_desc': _shortDesc.text.trim(),
      'long_desc': _longDesc.text.trim(),
      'specs': _parseSpecs(_specs.text),
      'includes': _lines(_includes.text),
      'mrp': mrp,
      'price': price,
      'gst_percent': double.tryParse(_gst.text.trim()) ?? 18,
      'stock': int.tryParse(_stock.text.trim()) ?? 0,
      'images': _images,
      'is_featured': _featured,
      'is_active': _active,
    };

    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).saveProduct(id: _isNew ? null : widget.productId, values: values);
      if (!mounted) return;
      context.pop();
    } catch (e, s) {
      logError('save product', e, s);
      if (mounted) _snack('Could not save. A product with this name may already exist.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this product?'),
        content: const Text('Customers will no longer see it. Past orders keep their record.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteProduct(widget.productId);
      if (mounted) context.pop();
    } catch (e, s) {
      logError('delete product', e, s);
      if (mounted) _snack('Could not delete the product.');
    }
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _number(String? v) => (v == null || double.tryParse(v.trim()) == null) ? 'Enter a number' : null;

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider).asData?.value ?? const <Product>[];
    final categories = ref.watch(categoriesProvider).asData?.value ?? const <Category>[];

    if (!_initialised) {
      if (_isNew) {
        _initialised = true;
      } else {
        for (final p in products) {
          if (p.id == widget.productId) {
            _fill(p);
            _initialised = true;
            break;
          }
        }
      }
    }

    final theme = Theme.of(context);
    final ready = _isNew || _initialised;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New product' : 'Edit product'),
        actions: [
          if (!_isNew)
            IconButton(tooltip: 'Delete', onPressed: _busy ? null : _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: !ready
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _section(theme, 'Basics'),
                    _field(_name, 'Name', validator: _req),
                    _field(_slug, 'Slug (leave empty to create from name)'),
                    DropdownButtonFormField<String?>(
                      initialValue: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('No category')),
                        for (final c in categories) DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                    const SizedBox(height: 12),
                    _field(_brand, 'Brand'),
                    _field(_shortDesc, 'Short description', maxLines: 2),
                    _field(_longDesc, 'Long description', maxLines: 6),
                    _section(theme, 'Price and stock'),
                    Row(
                      children: [
                        Expanded(child: _field(_mrp, 'MRP (₹)', keyboard: TextInputType.number, validator: _number)),
                        const SizedBox(width: 12),
                        Expanded(child: _field(_price, 'Selling price (₹)', keyboard: TextInputType.number, validator: _number)),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(child: _field(_gst, 'GST %', keyboard: TextInputType.number, validator: _number)),
                        const SizedBox(width: 12),
                        Expanded(child: _field(_stock, 'Stock', keyboard: TextInputType.number, validator: _number)),
                      ],
                    ),
                    _section(theme, 'Details'),
                    _field(_specs, 'Specifications, one per line as "Key: Value"', maxLines: 6),
                    _field(_includes, 'What is in the box, one item per line', maxLines: 4),
                    _section(theme, 'Images'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < _images.length; i++)
                          SizedBox(
                            width: 96,
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: NetImage(url: storageUrl('product-images', _images[i]), width: 96, height: 96, decodeWidth: 192),
                                ),
                                TextButton(
                                  onPressed: () => setState(() => _images = [..._images]..removeAt(i)),
                                  child: const Text('Remove'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _addImages,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(_busy ? 'Uploading...' : 'Add images'),
                    ),
                    _section(theme, 'Visibility'),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Live in the shop'),
                      value: _active,
                      onChanged: (v) => setState(() => _active = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Featured on home'),
                      value: _featured,
                      onChanged: (v) => setState(() => _featured = v),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : _save,
                      child: Text(_busy ? 'Please wait...' : 'Save product'),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _section(ThemeData theme, String title) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(title, style: theme.textTheme.titleMedium),
      );

  Widget _field(
    TextEditingController c,
    String label, {
    int maxLines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboard,
        validator: validator,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
