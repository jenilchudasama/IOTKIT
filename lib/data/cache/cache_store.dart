import 'dart:convert';


import '../../core/logging/log.dart';
import 'app_database.dart';

/// Stores raw JSON rows per key. Failures are logged and never block the UI.
class CacheStore {
  CacheStore(this._db);

  final AppDatabase _db;

  Future<List<Map<String, dynamic>>?> readRows(String key) async {
    try {
      final row = await (_db.select(_db.kvCache)..where((t) => t.key.equals(key))).getSingleOrNull();
      if (row == null) return null;
      final decoded = jsonDecode(row.value) as List;
      return decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e, s) {
      logError('cache read $key', e, s);
      return null;
    }
  }

  Future<void> writeRows(String key, List<Map<String, dynamic>> rows) async {
    try {
      await _db.into(_db.kvCache).insertOnConflictUpdate(
            KvCacheCompanion.insert(
              key: key,
              value: jsonEncode(rows),
              updatedAt: DateTime.now().millisecondsSinceEpoch,
            ),
          );
    } catch (e, s) {
      logError('cache write $key', e, s);
    }
  }

  Future<void> clear() async {
    try {
      await _db.delete(_db.kvCache).go();
    } catch (e, s) {
      logError('cache clear', e, s);
    }
  }
}
