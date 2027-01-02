import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/recurring_repository.dart';

import 'helpers.dart';

void main() {
  setUpAll(initTestDatabaseFactory);

  test('a version 1 database upgrades and keeps its rows', () async {
    final path = tempDbPath();
    final old = await openDatabase(path, version: 1, onCreate: (db, _) async {
      await db.execute('CREATE TABLE categories (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, '
          'type TEXT NOT NULL, icon_name TEXT NOT NULL, color_hex TEXT NOT NULL, '
          'sort_order INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)');
      await db.execute('CREATE TABLE budgets (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, '
          "target_amount_minor INTEGER NOT NULL, line_items_json TEXT NOT NULL DEFAULT '[]')");
      await db.execute('CREATE TABLE recurring_schedules (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'name TEXT NOT NULL, frequency TEXT NOT NULL, amount_minor INTEGER, start_date TEXT NOT NULL)');
      await db.insert('budgets', {'name': 'Food', 'target_amount_minor': 5000});
      await db.insert('recurring_schedules',
          {'name': 'Rent', 'frequency': 'monthly', 'amount_minor': 100, 'start_date': '2026-01-31T00:00:00.000'});
    });
    await old.close();

    final db = await AppDatabase.open(path: path);
    addTearDown(db.close);
    final budget = (await BudgetRepository(db).getAll()).single;
    expect(budget.name, 'Food');
    expect(budget.currencyCode, 'USD');
    expect(budget.categoryId, isNull);
    expect((await RecurringRepository(db).getAll()).single.currencyCode, 'USD');
    expect((await RateRepository(db).getAll())['MYR'], 4180000);
  });
}
