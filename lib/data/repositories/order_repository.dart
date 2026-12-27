import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

/// Cash on delivery only. The database prices the order, reduces stock and
/// returns the new order id. The policy version is stored with the order.
class OrderRepository {
  OrderRepository(this._client);

  final SupabaseClient _client;

  Stream<List<AppOrder>> watchOrders() {
    // RLS returns only the signed-in customer's orders; admins receive all.
    return _client.from('orders').stream(primaryKey: ['id']).map((rows) {
      final list = rows.map(AppOrder.fromJson).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String> placeOrder({
    required List<({String productId, int qty})> lines,
    required Map<String, dynamic> address,
    required String policyVersion,
  }) async {
    final id = await _client.rpc('place_order', params: {
      'p_items': [for (final l in lines) {'product_id': l.productId, 'qty': l.qty}],
      'p_address': address,
      'p_policy_version': policyVersion,
    });
    return '$id';
  }

  /// Returns the shipment only when the number belongs to this customer. Null otherwise.
  Future<TrackingResult?> trackOrder(String trackingNo) async {
    final data = await _client.rpc('track_order', params: {'p_tracking': trackingNo.trim()});
    if (data is! Map) return null;
    return TrackingResult.fromJson(Map<String, dynamic>.from(data));
  }

  Stream<List<AppNotification>> watchNotifications() {
    final uid = _client.auth.currentUser?.id;
    return _client.from('notifications').stream(primaryKey: ['id']).eq('user_id', uid ?? '').map((rows) {
      final list = rows.map(AppNotification.fromJson).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markNotificationRead(String id) async {
    await _client.from('notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
  }

  /// Customer cancels only while the store has not confirmed the order.
  Future<void> cancelOrder(String orderId) async {
    await _client.rpc('cancel_order', params: {'p_order_id': orderId});
  }
}
