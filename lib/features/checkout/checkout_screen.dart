import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/formatters.dart';
import '../../core/location/pincode_lookup.dart';
import '../../core/logging/log.dart';
import '../../core/policy/policy_text.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../cart/cart_screen.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _line1 = TextEditingController();
  final _line2 = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _pin = TextEditingController();
  List<String> _areas = const [];
  String? _selectedArea;
  bool _pinBusy = false;
  String? _pinNote;
  int _pinRequest = 0;

  /// Fills city and state from the PIN, then offers the post office areas.
  Future<void> _onPinChanged(String value) async {
    final pin = value.trim();
    final req = ++_pinRequest;
    if (pin.length != 6) {
      setState(() {
        _areas = const [];
        _selectedArea = null;
        _pinNote = null;
      });
      return;
    }
    setState(() {
      _pinBusy = true;
      _pinNote = null;
    });
    final info = await lookupPincode(pin);
    if (!mounted || req != _pinRequest) return;
    setState(() {
      _pinBusy = false;
      if (info == null) {
        _pinNote = 'PIN not found. Enter city and state by hand.';
        _areas = const [];
        _selectedArea = null;
        return;
      }
      _city.text = info.city;
      _state.text = info.state;
      _areas = info.areas;
      _selectedArea = info.areas.isEmpty ? null : info.areas.first;
      if (_selectedArea != null && _line2.text.trim().isEmpty) _line2.text = _selectedArea!;
    });
  }
  bool _busy = false;
  bool _agreed = false;
  bool _saveAddress = true;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  /// Fills the form from the address saved at an earlier checkout.
  Future<void> _prefill() async {
    try {
      final saved = await ref.read(accountRepositoryProvider).fetchDefaultAddress();
      if (saved == null || !mounted) return;
      String v(String k) => (saved[k] ?? '').toString();
      setState(() {
        _name.text = v('full_name');
        _phone.text = v('phone');
        _line1.text = v('line1');
        _line2.text = v('line2');
        _city.text = v('city');
        _state.text = v('state');
        _pin.text = v('pin');
      });
    } catch (e, s) {
      logError('load saved address', e, s);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _line1, _line2, _city, _state, _pin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _placeOrder(List<CartLineView> lines) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the policies to place the order.')),
      );
      return;
    }
    setState(() => _busy = true);
    final Map<String, dynamic> address = {
      'full_name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'line1': _line1.text.trim(),
      'line2': _line2.text.trim(),
      'city': _city.text.trim(),
      'state': _state.text.trim(),
      'pin': _pin.text.trim(),
    };
    try {
      final id = await ref.read(orderRepositoryProvider).placeOrder(
        lines: [for (final l in lines) (productId: l.product.id, qty: l.qty)],
        address: address,
        policyVersion: policyVersion,
      );
      if (_saveAddress) {
        try {
          await ref.read(accountRepositoryProvider).saveDefaultAddress(address);
        } catch (e, s) {
          logError('save address', e, s);
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order placed. Reference ${id.substring(0, 8).toUpperCase()}')),
      );
      context.go('/orders');
    } catch (e, s) {
      logError('place order', e, s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendly(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendly(Object e) {
    final text = e.toString();
    if (text.contains('out of stock')) return 'Some items just went out of stock. Check your cart.';
    if (text.contains('no longer available')) return 'An item is no longer available. Check your cart.';
    return 'The order was not placed. Please try again.';
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider).asData?.value ?? const <Product>[];
    final rows = ref.watch(cartRowsProvider).asData?.value ?? const <CartRow>[];
    final settings = ref.watch(settingsProvider).asData?.value ?? StoreSettings.defaults;
    final lines = buildCartLines(rows, products);
    final subtotal = lines.fold<double>(0, (sum, l) => sum + l.lineTotal);
    final shipping = subtotal >= settings.freeShippingAbove ? 0.0 : settings.shippingFee;
    final total = subtotal + shipping;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: lines.isEmpty
          ? const Center(child: Text('Your cart is empty.'))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Delivery address', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Full name'), validator: _required),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Mobile number'),
                          validator: (v) => (v == null || v.trim().length < 10) ? 'Enter 10 digits' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(controller: _line1, decoration: const InputDecoration(labelText: 'Address line 1'), validator: _required),
                        const SizedBox(height: 12),
                        TextFormField(controller: _line2, decoration: const InputDecoration(labelText: 'Address line 2 (optional)')),
                        const SizedBox(height: 12),
                        TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'City'), validator: _required),
                        const SizedBox(height: 12),
                        TextFormField(controller: _state, decoration: const InputDecoration(labelText: 'State'), validator: _required),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _pin,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          onChanged: _onPinChanged,
                          decoration: InputDecoration(
                            labelText: 'PIN code',
                            counterText: '',
                            helperText: _pinBusy ? 'Finding city and state...' : _pinNote,
                            suffixIcon: _pinBusy
                                ? const Padding(
                                    padding: EdgeInsets.all(14),
                                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                  )
                                : null,
                          ),
                          validator: (v) => (v == null || v.trim().length != 6) ? 'Enter 6 digits' : null,
                        ),
                        if (_areas.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            key: ValueKey(_areas.join('|')),
                            initialValue: _selectedArea,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Post office / area'),
                            items: [for (final a in _areas) DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))],
                            onChanged: (v) {
                              setState(() {
                                _selectedArea = v;
                                if (v != null) _line2.text = v;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _saveAddress,
                    onChanged: (v) => setState(() => _saveAddress = v ?? false),
                    title: const Text('Save this address for next time'),
                  ),
                  const SizedBox(height: 24),
                  Text('Order summary', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(child: Text('${l.product.name} x ${l.qty}')),
                          Text(formatInr(l.lineTotal)),
                        ],
                      ),
                    ),
                  const Divider(height: 24),
                  Row(children: [const Text('Shipping'), const Spacer(), Text(shipping == 0 ? 'Free' : formatInr(shipping))]),
                  const SizedBox(height: 4),
                  Row(children: [const Text('Total'), const Spacer(), Text(formatInr(total), style: theme.textTheme.titleMedium)]),
                  const SizedBox(height: 16),
                  Text('Payment: cash on delivery. Pay the delivery person when the order arrives.', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 20),
                  Text('Important', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Please check your order details carefully before placing an order. Record a complete unboxing video when you receive your package. Once the correct product is delivered, it cannot be returned or cancelled under this voluntary policy, subject to applicable consumer protection laws.',
                    style: theme.textTheme.bodySmall,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _agreed,
                    onChanged: (v) => setState(() => _agreed = v ?? false),
                    title: const Text('I have read and agree to the Order Cancellation Policy and the Return and Replacement Policy.'),
                    subtitle: TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                      onPressed: () => context.push('/policies'),
                      child: const Text('Read the policies'),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: FilledButton(
                  onPressed: _busy || !_agreed ? null : () => _placeOrder(lines),
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text('Place order, ${formatInr(total)}'),
                ),
              ),
            ),
    );
  }
}
