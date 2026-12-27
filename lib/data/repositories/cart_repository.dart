import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

class CartRepository {
  CartRepository(this._client);

  final SupabaseClient _client;

  static const maxQty = 20;

  Stream<List<CartRow>> watchCart(String userId) {
    return _client
        .from('cart_items')
        .stream(primaryKey: ['user_id', 'product_id'])
        .eq('user_id', userId)
        .map((rows) => rows.map(CartRow.fromJson).toList());
  }

  Stream<Set<String>> watchWishlist(String userId) {
    return _client
        .from('wishlist_items')
        .stream(primaryKey: ['user_id', 'product_id'])
        .eq('user_id', userId)
        .map((rows) => rows.map((r) => '${r['product_id']}').toSet());
  }

  String _requireUser() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in first');
    return uid;
  }

  Future<void> setQty(String productId, int qty) async {
    final uid = _requireUser();
    if (qty < 1) {
      await _client.from('cart_items').delete().eq('user_id', uid).eq('product_id', productId);
      return;
    }
    await _client.from('cart_items').upsert({
      'user_id': uid,
      'product_id': productId,
      'qty': qty.clamp(1, maxQty),
    });
  }

  Future<void> add(String productId) async {
    final uid = _requireUser();
    final existing = await _client
        .from('cart_items')
        .select('qty')
        .eq('user_id', uid)
        .eq('product_id', productId)
        .maybeSingle();
    final current = existing == null ? 0 : (existing['qty'] as num).toInt();
    await setQty(productId, current + 1);
  }

  Future<void> toggleWishlist(String productId, {required bool isSaved}) async {
    final uid = _requireUser();
    if (isSaved) {
      await _client.from('wishlist_items').delete().eq('user_id', uid).eq('product_id', productId);
    } else {
      await _client.from('wishlist_items').upsert({'user_id': uid, 'product_id': productId});
    }
  }
}
