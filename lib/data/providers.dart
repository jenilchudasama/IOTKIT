import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cache/app_database.dart';
import 'cache/cache_store.dart';
import 'models/models.dart';
import 'repositories/account_repository.dart';
import 'repositories/admin_repository.dart';
import 'repositories/cart_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/returns_repository.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final cacheStoreProvider = Provider<CacheStore>((ref) => CacheStore(ref.watch(appDatabaseProvider)));

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(supabaseProvider), ref.watch(cacheStoreProvider)),
);

final cartRepositoryProvider = Provider<CartRepository>((ref) => CartRepository(ref.watch(supabaseProvider)));

final orderRepositoryProvider = Provider<OrderRepository>((ref) => OrderRepository(ref.watch(supabaseProvider)));

final accountRepositoryProvider = Provider<AccountRepository>((ref) => AccountRepository(ref.watch(supabaseProvider)));

final adminRepositoryProvider = Provider<AdminRepository>((ref) => AdminRepository(ref.watch(supabaseProvider)));

/// Current user id, emitted right away and again on every sign in or out.
final authUserIdProvider = StreamProvider<String?>((ref) async* {
  final client = ref.watch(supabaseProvider);
  yield client.auth.currentUser?.id;
  yield* client.auth.onAuthStateChange.map((state) => state.session?.user.id);
});

// Catalog streams stay alive so moving between tabs does not refetch.
final productsProvider = StreamProvider<List<Product>>((ref) {
  ref.keepAlive();
  return ref.watch(catalogRepositoryProvider).watchProducts();
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  ref.keepAlive();
  return ref.watch(catalogRepositoryProvider).watchCategories();
});

final bannersProvider = StreamProvider<List<PromoBanner>>((ref) {
  ref.keepAlive();
  return ref.watch(catalogRepositoryProvider).watchBanners();
});

final settingsProvider = StreamProvider<StoreSettings>((ref) {
  ref.keepAlive();
  return ref.watch(catalogRepositoryProvider).watchSettings();
});

final cartRowsProvider = StreamProvider<List<CartRow>>((ref) {
  final uid = ref.watch(authUserIdProvider).asData?.value;
  if (uid == null) return Stream.value(const <CartRow>[]);
  return ref.watch(cartRepositoryProvider).watchCart(uid);
});

final wishlistProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(authUserIdProvider).asData?.value;
  if (uid == null) return Stream.value(const <String>{});
  return ref.watch(cartRepositoryProvider).watchWishlist(uid);
});

final ordersProvider = StreamProvider<List<AppOrder>>((ref) {
  final uid = ref.watch(authUserIdProvider).asData?.value;
  if (uid == null) return Stream.value(const <AppOrder>[]);
  return ref.watch(orderRepositoryProvider).watchOrders();
});

final returnsRepositoryProvider = Provider<ReturnsRepository>((ref) => ReturnsRepository(ref.watch(supabaseProvider)));

final returnRequestsProvider = StreamProvider<List<ReturnRequest>>((ref) {
  final uid = ref.watch(authUserIdProvider).asData?.value;
  if (uid == null) return Stream.value(const <ReturnRequest>[]);
  return ref.watch(returnsRepositoryProvider).watchReturns();
});

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final uid = ref.watch(authUserIdProvider).asData?.value;
  if (uid == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(orderRepositoryProvider).watchNotifications();
});

/// Wishlist changes shown before the server confirms them. Cleared when the
/// server answers, or when the request fails or times out.
final wishlistOverridesProvider = Provider<ValueNotifier<Map<String, bool>>>((ref) {
  final notifier = ValueNotifier<Map<String, bool>>({});
  ref.onDispose(notifier.dispose);
  return notifier;
});
