import 'package:supabase_flutter/supabase_flutter.dart';

/// Public URL for a file stored in a Supabase bucket. Buckets are public for
/// reads; only admins can write (see supabase/migrations/0004_storage.sql).
String storageUrl(String bucket, String path) {
  if (path.isEmpty) return '';
  if (path.startsWith('http')) return path;
  return Supabase.instance.client.storage.from(bucket).getPublicUrl(path);
}
