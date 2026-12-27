import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/logging/log.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeName = TextEditingController();
  final _supportEmail = TextEditingController();
  final _supportPhone = TextEditingController();
  final _shippingFee = TextEditingController();
  final _freeAbove = TextEditingController();
  final _announcement = TextEditingController();
  bool _initialised = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_storeName, _supportEmail, _supportPhone, _shippingFee, _freeAbove, _announcement]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(StoreSettings s) {
    _storeName.text = s.storeName;
    _supportEmail.text = s.supportEmail;
    _supportPhone.text = s.supportPhone;
    _shippingFee.text = s.shippingFee.toStringAsFixed(0);
    _freeAbove.text = s.freeShippingAbove.toStringAsFixed(0);
    _announcement.text = s.announcement;
    _initialised = true;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).saveSettings({
        'store_name': _storeName.text.trim(),
        'support_email': _supportEmail.text.trim(),
        'support_phone': _supportPhone.text.trim(),
        'shipping_fee': double.parse(_shippingFee.text.trim()),
        'free_shipping_above': double.parse(_freeAbove.text.trim()),
        'announcement': _announcement.text.trim(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved.')));
    } catch (e, s) {
      logError('save settings', e, s);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save settings.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _num(String? v) => (v == null || double.tryParse(v.trim()) == null) ? 'Enter a number' : null;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(settingsProvider);
    if (!_initialised && async.asData != null) _fill(async.asData!.value);

    return Scaffold(
      appBar: AppBar(title: const Text('Store settings')),
      body: SafeArea(
        child: !_initialised
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextFormField(controller: _storeName, decoration: const InputDecoration(labelText: 'Store name')),
                    const SizedBox(height: 16),
                    TextFormField(controller: _supportEmail, decoration: const InputDecoration(labelText: 'Support email')),
                    const SizedBox(height: 16),
                    TextFormField(controller: _supportPhone, decoration: const InputDecoration(labelText: 'Support phone')),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _shippingFee,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Shipping fee (₹)'),
                      validator: _num,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _freeAbove,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Free shipping above (₹)'),
                      validator: _num,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _announcement,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Announcement bar text'),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : _save,
                      child: Text(_busy ? 'Saving...' : 'Save settings'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
