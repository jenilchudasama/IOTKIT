import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/env.dart';
import '../../core/config/formatters.dart';
import '../../core/layout/responsive.dart';
import '../../core/logging/log.dart';
import '../../core/motion/motion.dart';
import '../../core/motion/press_scale.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';

final profileProvider = FutureProvider<Map<String, dynamic>?>((ref) {
  ref.watch(authUserIdProvider);
  return ref.watch(accountRepositoryProvider).fetchProfile();
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'Your profile, cart and wishlist are removed. Past orders stay on record for accounting, without your name.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep account')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(accountRepositoryProvider).deleteAccount();
    } catch (e, s) {
      logError('delete account', e, s);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The account could not be deleted. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).asData?.value;
    final settings = ref.watch(settingsProvider).asData?.value;
    final orders = ref.watch(ordersProvider).asData?.value ?? const <AppOrder>[];
    final wishlist = ref.watch(wishlistProvider).asData?.value ?? const <String>{};
    final cart = ref.watch(cartRowsProvider).asData?.value ?? const [];
    final notes = ref.watch(notificationsProvider).asData?.value ?? const <AppNotification>[];
    final isAdmin = profile?['role'] == 'admin';
    final name = sentenceCase((profile?['full_name'] as String?) ?? '');
    final email = profile?['email'] as String? ?? '';
    final phone = profile?['phone'] as String? ?? '';
    final unread = notes.where((n) => !n.read).length;
    final cartCount = cart.fold<int>(0, (sum, r) => sum + r.qty);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My account')),
      body: SafeArea(
        bottom: false,
        child: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              FadeSlideIn(
                index: 0,
                child: _IdentityCard(name: name, email: email, phone: phone, isAdmin: isAdmin),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 1,
                child: _QuickRow(
                  items: [
                    _Quick(Icons.inventory_2_outlined, 'Orders', '${orders.length}', () => context.go('/orders')),
                    _Quick(Icons.local_shipping_outlined, 'Track', '', () => context.push('/track')),
                    _Quick(Icons.shopping_bag_outlined, 'Cart', '$cartCount', () => context.go('/cart')),
                    _Quick(Icons.favorite_border, 'Wishlist', '${wishlist.length}', () => context.push('/wishlist')),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _Section(
                title: 'Orders and updates',
                index: 2,
                items: [
                  _Item(
                    Icons.notifications_none,
                    'Notifications',
                    AppGradients.sunrise,
                    () => context.push('/notifications'),
                    badge: unread > 0 ? '$unread' : null,
                  ),
                  _Item(Icons.receipt_long_outlined, 'My orders', AppGradients.lagoon, () => context.go('/orders')),
                  _Item(Icons.route_outlined, 'Track a shipment', AppGradients.meadow, () => context.push('/track')),
                  if (isAdmin)
                    _Item(Icons.admin_panel_settings_outlined, 'Admin dashboard', AppGradients.blush, () => context.go('/admin')),
                ],
              ),
              const SizedBox(height: 18),
              _Section(
                title: 'Help and policies',
                index: 3,
                items: [
                  _Item(Icons.description_outlined, 'Terms and policies', AppGradients.lagoon, () => context.push('/policies')),
                  if (settings != null && settings.supportEmail.isNotEmpty)
                    _Item(
                      Icons.mail_outline,
                      'Email support',
                      AppGradients.meadow,
                      () => launchUrl(Uri(scheme: 'mailto', path: settings.supportEmail)),
                      detail: settings.supportEmail,
                    ),
                  if (settings != null && settings.supportPhone.isNotEmpty)
                    _Item(
                      Icons.call_outlined,
                      'Call support',
                      AppGradients.meadow,
                      () => launchUrl(Uri(scheme: 'tel', path: settings.supportPhone)),
                      detail: settings.supportPhone,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _Section(
                title: 'Device',
                index: 4,
                items: [
                  _Item(Icons.cleaning_services_outlined, 'Clear saved data', AppGradients.sunrise, () async {
                    await ref.read(cacheStoreProvider).clear();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved data cleared.')));
                    }
                  }),
                ],
              ),
              const SizedBox(height: 28),
              OutlinedButton.icon(
                onPressed: () => ref.read(accountRepositoryProvider).signOut(),
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _confirmDelete(context, ref),
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                child: const Text('Delete my account'),
              ),
              const SizedBox(height: 16),
              Center(child: Text(Env.appName, style: theme.textTheme.bodySmall)),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.name, required this.email, required this.phone, required this.isAdmin});

  final String name;
  final String email;
  final String phone;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = (name.isNotEmpty ? name : email).characters.firstOrNull?.toUpperCase() ?? '?';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: AppGradients.lagoon, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            child: Text(initial, style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Welcome' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                if (email.isNotEmpty)
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '+91 $phone',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAdmin ? 'Store owner' : 'Customer',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Quick {
  const _Quick(this.icon, this.label, this.value, this.onTap);

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
}

/// Four equal shortcuts in one card, like the top row of a store account page.
class _QuickRow extends StatelessWidget {
  const _QuickRow({required this.items});

  final List<_Quick> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Row(
          children: [
            for (final q in items)
              Expanded(
                child: PressScale(
                  onTap: q.onTap,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(q.icon, color: theme.colorScheme.primary),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          q.value.isEmpty ? q.label : '${q.label} (${q.value})',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          maxLines: 1,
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

class _Item {
  const _Item(this.icon, this.label, this.gradient, this.onTap, {this.badge, this.detail});

  final IconData icon;
  final String label;
  final Gradient gradient;
  final VoidCallback onTap;
  final String? badge;
  final String? detail;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.index, required this.items});

  final String title;
  final int index;
  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FadeSlideIn(
      index: index,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(sentenceCase(title), style: theme.textTheme.titleMedium),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) Divider(height: 1, indent: 60, color: theme.colorScheme.outlineVariant),
                  InkWell(
                    onTap: items[i].onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(gradient: items[i].gradient, borderRadius: BorderRadius.circular(11)),
                            child: Icon(items[i].icon, color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(items[i].label, style: theme.textTheme.bodyLarge),
                                if (items[i].detail != null)
                                  Text(
                                    items[i].detail!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          if (items[i].badge != null)
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(12)),
                              child: Text(items[i].badge!, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
