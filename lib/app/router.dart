import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../features/admin/admin_banners_screen.dart';
import '../features/admin/admin_invoice_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/wishlist/wishlist_screen.dart';
import '../features/admin/admin_returns_screen.dart';
import '../features/policies/policies_screen.dart';
import '../features/auth/verify_screen.dart';
import '../features/track/track_screen.dart';
import '../features/admin/admin_categories_screen.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/admin_orders_screen.dart';
import '../features/admin/admin_products_screen.dart';
import '../features/admin/admin_settings_screen.dart';
import '../features/admin/product_editor_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/cart/cart_screen.dart';
import '../features/checkout/checkout_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/shell/main_shell.dart';
import '../features/shop/home_screen.dart';
import '../features/shop/product_detail_screen.dart';
import '../features/splash/splash_screen.dart';
import 'session.dart';

final sessionProvider = Provider<SessionController>((ref) {
  final session = SessionController(ref.watch(supabaseProvider));
  ref.onDispose(session.dispose);
  return session;
});

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: session,
    redirect: (context, state) {
      final path = state.uri.path;

      // /verify stays put: a reset code signs the user in before the new password is typed.
      if (session.isLoading) return path == '/splash' || path == '/verify' ? null : '/splash';
      if (!session.isSignedIn) return (path == '/sign-in' || path == '/policies' || path == '/verify') ? null : '/sign-in';
      if (path == '/sign-in' || path == '/splash') return session.isAdmin ? '/admin' : '/';
      if (path.startsWith('/admin') && !session.isAdmin) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/sign-in', builder: (context, state) => const SignInScreen()),
      GoRoute(
        path: '/verify',
        builder: (context, state) => VerifyScreen(
          email: state.uri.queryParameters['email'] ?? '',
          purpose: state.uri.queryParameters['purpose'] ?? 'signup',
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/orders', builder: (context, state) => const OrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/product/:id',
        builder: (context, state) => ProductDetailScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/checkout', builder: (context, state) => const CheckoutScreen()),
      GoRoute(path: '/admin', builder: (context, state) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/products', builder: (context, state) => const AdminProductsScreen()),
      GoRoute(
        path: '/admin/products/:id',
        builder: (context, state) => ProductEditorScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/admin/orders', builder: (context, state) => const AdminOrdersScreen()),
      GoRoute(path: '/admin/categories', builder: (context, state) => const AdminCategoriesScreen()),
      GoRoute(path: '/admin/banners', builder: (context, state) => const AdminBannersScreen()),
      GoRoute(path: '/policies', builder: (context, state) => const PoliciesScreen()),
      GoRoute(
        path: '/track',
        builder: (context, state) => TrackScreen(initialNumber: state.uri.queryParameters['no'] ?? ''),
      ),
      GoRoute(path: '/admin/returns', builder: (context, state) => const AdminReturnsScreen()),
      GoRoute(path: '/admin/settings', builder: (context, state) => const AdminSettingsScreen()),
      GoRoute(
        path: '/admin/invoice/:id',
        builder: (context, state) => AdminInvoiceScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/wishlist', builder: (context, state) => const WishlistScreen()),
    ],
  );
});
