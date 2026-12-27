import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

class ReturnsRepository {
  ReturnsRepository(this._client);

  final SupabaseClient _client;

  static const evidenceBucket = 'return-evidence';

  /// Customer sees own requests; admin sees all (RLS).
  Stream<List<ReturnRequest>> watchReturns() {
    return _client.from('return_requests').stream(primaryKey: ['id']).map((rows) {
      final list = rows.map(ReturnRequest.fromJson).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Uploads one file to the customer's private folder. Returns the storage path.
  Future<String> uploadEvidence({
    required Uint8List bytes,
    required String extension,
    required String contentType,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in first');
    final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from(evidenceBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  Future<void> submit({
    required String orderId,
    required String reason,
    required List<String> photoPaths,
    required String videoPath,
  }) async {
    await _client.rpc('create_return_request', params: {
      'p_order_id': orderId,
      'p_reason': reason,
      'p_photos': photoPaths,
      'p_video': videoPath,
    });
  }

  /// Short-lived link for admin to open evidence. Expires after one hour.
  Future<String> signedUrl(String path) {
    return _client.storage.from(evidenceBucket).createSignedUrl(path, 3600);
  }

  Future<void> review({required String id, required String status, required String note}) async {
    await _client.from('return_requests').update({'status': status, 'admin_note': note}).eq('id', id);
  }
}
