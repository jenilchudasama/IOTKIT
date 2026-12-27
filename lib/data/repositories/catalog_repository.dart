import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../cache/cache_store.dart';
import '../models/models.dart';

/// Live catalog. Each stream first yields the cached rows (instant paint),
/// then every Realtime update from Supabase, which is also written to cache.
/// RLS decides the rows: customers receive only active items, admins receive all.
class CatalogRepository {
  CatalogRepository(this._client, this._cache);

  final SupabaseClient _client;
  final CacheStore _cache;

  Stream<List<Map<String, dynamic>>> _withCache(
    String key,
    Stream<List<Map<String, dynamic>>> live,
  ) async* {
    final cached = await _cache.readRows(key);
    if (cached != null) yield cached;
    await for (final rows in live) {
      unawaited(_cache.writeRows(key, rows));
      yield rows;
    }
  }

  Stream<List<Product>> watchProducts() {
    final live = _client.from('products').stream(primaryKey: ['id']);
    return _withCache('products', live).map((rows) {
      final list = rows.map(Product.fromJson).toList()..sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  Stream<List<Category>> watchCategories() {
    final live = _client.from('categories').stream(primaryKey: ['id']);
    return _withCache('categories', live).map((rows) {
      final list = rows.map(Category.fromJson).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

  Stream<List<PromoBanner>> watchBanners() {
    final live = _client.from('banners').stream(primaryKey: ['id']);
    return _withCache('banners', live).map((rows) {
      final list = rows.map(PromoBanner.fromJson).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

  Stream<StoreSettings> watchSettings() {
    final live = _client.from('settings').stream(primaryKey: ['id']);
    return _withCache('settings', live).map((rows) {
      if (rows.isEmpty) return StoreSettings.defaults;
      return StoreSettings.fromJson(rows.first);
    });
  }
}
