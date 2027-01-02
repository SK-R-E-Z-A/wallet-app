import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wallet_app/data/database/app_database.dart';

void initTestDatabaseFactory() {
  sqfliteFfiInit();
  // No isolate: widget tests cannot wait for real isolate messages.
  databaseFactory = databaseFactoryFfiNoIsolate;
}

String tempDbPath() {
  final dir = Directory.systemTemp.createTempSync('wallet_test_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return p.join(dir.path, 'test.db');
}

Future<AppDatabase> openTestDatabase() async {
  final db = await AppDatabase.open(path: tempDbPath());
  addTearDown(db.close);
  return db;
}
