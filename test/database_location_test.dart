import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/database/database_location.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';

import 'helpers.dart';

void main() {
  setUpAll(initTestDatabaseFactory);

  Future<void> createWith(String path, String wallet) async {
    final db = await AppDatabase.open(path: path);
    await WalletRepository(db).create(name: wallet, openingBalanceMinor: 1, currencyCode: 'USD');
    await db.close();
  }

  Future<String> walletIn(String path) async {
    final db = await AppDatabase.open(path: path);
    final name = (await WalletRepository(db).getAll()).single.name;
    await db.close();
    return name;
  }

  test('an older database is carried over once and kept', () async {
    final oldPath = tempDbPath();
    final newPath = p.join(p.dirname(tempDbPath()), 'app', 'wallet_app.db');
    await createWith(oldPath, 'Old');
    expect(await copyIntoAppData(oldPath: oldPath, newPath: newPath), newPath);
    expect(await walletIn(newPath), 'Old');
    expect(File(oldPath).existsSync(), isTrue);
  });

  test('a database already in place is never replaced', () async {
    final oldPath = tempDbPath();
    final newPath = tempDbPath();
    await createWith(oldPath, 'Old');
    await createWith(newPath, 'Current');
    await copyIntoAppData(oldPath: oldPath, newPath: newPath);
    expect(await walletIn(newPath), 'Current');
  });

  test('a first start has nothing to copy', () async {
    final newPath = tempDbPath();
    expect(await copyIntoAppData(oldPath: tempDbPath(), newPath: newPath), newPath);
    expect(File(newPath).existsSync(), isFalse);
  });
}
