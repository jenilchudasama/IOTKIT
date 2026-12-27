import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// One generic table: a key (e.g. "products") and the last JSON rows received.
/// The UI paints from here at once, then Realtime replaces it.
class KvCache extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [KvCache])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());

  /// Opens a database for tests too: pass a custom executor.
  AppDatabase.withExecutor(super.executor);

  @override
  int get schemaVersion => 1;

  static QueryExecutor _open() {
    return LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      final file = File(p.join(dir.path, 'iot_kit_cache.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
