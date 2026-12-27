import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

/// Admin writes. Each one is also checked by RLS (is_admin()), so a customer
/// session cannot succeed even if this code were changed.
class AdminRepository {
  AdminRepository(this._client);

  final SupabaseClient _client;

  static const productBucket = 'product-images';
  static const bannerBucket = 'banners';

  /// Compresses a picked file to WebP, max 1200 px. Returns null if the
  /// platform cannot compress (the original is then uploaded unchanged).
  Future<Uint8List?> compressToWebp(String path) {
    return FlutterImageCompress.compressWithFile(
      path,
      minWidth: 1200,
      minHeight: 1200,
      quality: 82,
      format: CompressFormat.webp,
    );
  }

  Future<String> uploadImage({required String bucket, required Uint8List bytes, String folder = 'uploads'}) async {
    final path = '$folder/${DateTime.now().microsecondsSinceEpoch}.webp';
    await _client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/webp', upsert: false),
        );
    return path;
  }

  String publicUrl(String bucket, String path) => _client.storage.from(bucket).getPublicUrl(path);

  Future<void> saveProduct({String? id, required Map<String, dynamic> values}) async {
    final payload = {...values, 'updated_at': DateTime.now().toUtc().toIso8601String()};
    if (id == null) {
      await _client.from('products').insert(payload);
    } else {
      await _client.from('products').update(payload).eq('id', id);
    }
  }

  Future<void> deleteProduct(String id) async {
    await _client.from('products').delete().eq('id', id);
  }

  Future<void> saveCategory({
    String? id,
    required String name,
    required String slug,
    required int sortOrder,
    required bool isActive,
    String level = 'easy',
  }) async {
    final values = {'name': name, 'slug': slug, 'sort_order': sortOrder, 'is_active': isActive, 'level': level};
    if (id == null) {
      await _client.from('categories').insert(values);
    } else {
      await _client.from('categories').update(values).eq('id', id);
    }
  }

  Future<void> cancelOrderWithRemark({required String orderId, required String reason}) async {
    await _client.rpc('admin_cancel_order', params: {'p_order_id': orderId, 'p_reason': reason.trim()});
  }

  Future<AppInvoice?> invoiceFor(String orderId) async {
    final row = await _client.from('invoices').select().eq('order_id', orderId).maybeSingle();
    return row == null ? null : AppInvoice.fromJson(row);
  }

  Future<void> saveInvoice({required String id, required Map<String, dynamic> values}) async {
    await _client.from('invoices').update({...values, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
  }

  Future<void> addShipmentEvent({required String orderId, required String location, required String note}) async {
    await _client.from('shipment_events').insert({'order_id': orderId, 'location': location, 'note': note});
  }

  Future<List<ShipmentEvent>> shipmentEvents(String orderId) async {
    final rows = await _client.from('shipment_events').select().eq('order_id', orderId).order('event_at', ascending: false);
    return [for (final r in rows) ShipmentEvent.fromJson(r)];
  }

  Future<void> deleteCategory(String id) async {
    await _client.from('categories').delete().eq('id', id);
  }

  Future<void> saveBanner({
    String? id,
    required String imagePath,
    required String title,
    required int sortOrder,
    required bool isActive,
  }) async {
    final values = {'image_path': imagePath, 'title': title, 'sort_order': sortOrder, 'is_active': isActive};
    if (id == null) {
      await _client.from('banners').insert(values);
    } else {
      await _client.from('banners').update(values).eq('id', id);
    }
  }

  Future<void> deleteBanner(String id) async {
    await _client.from('banners').delete().eq('id', id);
  }

  Future<void> saveSettings(Map<String, dynamic> values) async {
    await _client.from('settings').update(values).eq('id', 1);
  }

  Future<void> cancelOrder(String id) async {
    await _client.rpc('cancel_order', params: {'p_order_id': id});
  }

  Future<void> updateOrder({
    required String id,
    required String status,
    required String courier,
    required String trackingNo,
  }) async {
    await _client.from('orders').update({
      'status': status,
      'courier': courier,
      'tracking_no': trackingNo,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id);
  }
}
