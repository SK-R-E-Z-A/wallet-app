import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/app_settings.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late AppDatabase db;
  late Directory tmp;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('wallet_test_');
    db = await AppDatabase.open(path: p.join(tmp.path, 'test.db'));
  });

  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  test('wallet create + opening balance', () async {
    final repo = WalletRepository(db);
    final id = await repo.create(
      name: 'Cash',
      openingBalanceMinor: 10000,
      currencyCode: 'USD',
    );
    expect(await repo.getBalance(id), 10000);
  });

  test('income / expense / transfer move balances atomically', () async {
    final wallets = WalletRepository(db);
    final txs = TransactionRepository(db);
    final now = DateTime(2026, 1, 1);

    final a = await wallets.create(name: 'A', openingBalanceMinor: 0, currencyCode: 'USD');
    final b = await wallets.create(name: 'B', openingBalanceMinor: 0, currencyCode: 'USD');

    final catRepo = CategoryRepository(db);
    final catId = await catRepo.create(name: 'General', type: 'expense', iconName: 'all', colorHex: 'FF000000');

    await txs.addIncome(walletId: a, categoryId: catId, amountMinor: 5000, date: now, currencyCode: 'USD');
    await expectLater(wallets.getBalance(a), completion(5000));

    await txs.addExpense(walletId: a, categoryId: catId, amountMinor: 1000, date: now, currencyCode: 'USD');
    await expectLater(wallets.getBalance(a), completion(4000));

    await txs.addTransfer(
      fromWalletId: a,
      toWalletId: b,
      amountMinor: 2000,
      date: now,
      currencyCode: 'USD',
    );
    await expectLater(wallets.getBalance(a), completion(2000));
    await expectLater(wallets.getBalance(b), completion(2000));

    // Deleting one leg of a transfer must atomically delete both.
    final all = await txs.getAll();
    final outLeg = all.firstWhere((t) => t.type == 'transfer_out');
    await txs.delete(outLeg.id);

    await expectLater(wallets.getBalance(a), completion(4000));
    await expectLater(wallets.getBalance(b), completion(0));
    expect((await txs.getAll()).length, 2);
  });

  test('settings round trip', () async {
    final repo = SettingsRepository(db);
    var s = await repo.get();
    expect(s.baseCurrency, 'USD');
    await repo.update(AppSettings(
      id: 1,
      themeMode: 'dark',
      baseCurrency: 'EUR',
      firstDayOfWeek: 1,
    ));
    s = await repo.get();
    expect(s.themeMode, 'dark');
    expect(s.baseCurrency, 'EUR');
  });

  test('category round trip', () async {
    final repo = CategoryRepository(db);
    final id = await repo.create(
      name: 'Food',
      type: 'expense',
      iconName: 'restaurant',
      colorHex: 'FF000000',
    );
    final all = await repo.getAll();
    // A new database already holds the default categories.
    final created = all.singleWhere((c) => c.id == id);
    expect(created.name, 'Food');
    expect(created.type, 'expense');
  });
}
