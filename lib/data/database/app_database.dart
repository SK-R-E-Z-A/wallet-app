import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:wallet_app/core/constants/app_constants.dart';
import 'package:wallet_app/domain/models/app_settings.dart';
import 'package:wallet_app/domain/models/budget.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/models/recurring_schedule.dart';
import 'package:wallet_app/domain/models/transaction.dart' as model;
import 'package:wallet_app/domain/models/wallet.dart';

/// Thin wrapper around the sqflite [Database].
///
/// Exposes raw [Database] access; typed queries live in the repositories so
/// this layer stays concerned only with connection lifecycle and schema.
class AppDatabase {
  final Database db;

  /// Goes up after every write, so open screens know to reload.
  final ValueNotifier<int> revision = ValueNotifier(0);

  AppDatabase(this.db);

  /// Call after writing through [db] directly.
  void markChanged() => revision.value++;

  static Future<AppDatabase> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), 'wallet_app.db');
    await Directory(p.dirname(dbPath)).create(recursive: true);
    final db = await openDatabase(
      dbPath,
      version: kDbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return AppDatabase(db);
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE budgets ADD COLUMN category_id INTEGER REFERENCES categories (id) ON DELETE SET NULL');
      await db.execute("ALTER TABLE budgets ADD COLUMN currency_code TEXT NOT NULL DEFAULT 'USD'");
      await db.execute("ALTER TABLE recurring_schedules ADD COLUMN currency_code TEXT NOT NULL DEFAULT 'USD'");
      await _createExchangeRates(db);
    }
  }

  static Future<void> _createExchangeRates(Database db) async {
    await db.execute('''
      CREATE TABLE exchange_rates (
        currency_code TEXT PRIMARY KEY,
        micros_per_usd INTEGER NOT NULL
      )
    ''');
    for (final entry in kDefaultRateMicros.entries) {
      await db.insert('exchange_rates', {'currency_code': entry.key, 'micros_per_usd': entry.value});
    }
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        opening_balance_minor INTEGER NOT NULL DEFAULT 0,
        currency_code TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        date TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        wallet_id INTEGER NOT NULL,
        category_id INTEGER,
        transfer_group_id TEXT,
        note TEXT,
        FOREIGN KEY (wallet_id) REFERENCES wallets (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_tx_date ON transactions (date)');
    await db.execute('CREATE INDEX idx_tx_wallet ON transactions (wallet_id)');
    await db.execute('CREATE INDEX idx_tx_category ON transactions (category_id)');
    await db.execute('CREATE INDEX idx_tx_group ON transactions (transfer_group_id)');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        target_amount_minor INTEGER NOT NULL,
        line_items_json TEXT NOT NULL DEFAULT '[]',
        category_id INTEGER REFERENCES categories (id) ON DELETE SET NULL,
        currency_code TEXT NOT NULL DEFAULT 'USD'
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        frequency TEXT NOT NULL,
        amount_minor INTEGER,
        start_date TEXT NOT NULL,
        currency_code TEXT NOT NULL DEFAULT 'USD'
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        theme_mode TEXT NOT NULL DEFAULT 'system',
        base_currency TEXT NOT NULL DEFAULT 'USD',
        first_day_of_week INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await db.insert('app_settings', {
      'id': 1,
      'theme_mode': 'system',
      'base_currency': 'USD',
      'first_day_of_week': 1,
    });

    await _createExchangeRates(db);

    // Seed default categories
    final nowStr = DateTime.now().toIso8601String();
    final defaultCategories = [
      {'name': 'Food & Drinks', 'type': 'expense', 'icon_name': 'restaurant', 'color_hex': 'FFE91E63', 'sort_order': 1},
      {'name': 'Groceries', 'type': 'expense', 'icon_name': 'shopping_cart', 'color_hex': 'FF9C27B0', 'sort_order': 2},
      {'name': 'Housing', 'type': 'expense', 'icon_name': 'home', 'color_hex': 'FF3F51B5', 'sort_order': 3},
      {'name': 'Transportation', 'type': 'expense', 'icon_name': 'directions_car', 'color_hex': 'FF2196F3', 'sort_order': 4},
      {'name': 'Entertainment', 'type': 'expense', 'icon_name': 'movie', 'color_hex': 'FF00BCD4', 'sort_order': 5},
      {'name': 'Utilities', 'type': 'expense', 'icon_name': 'bolt', 'color_hex': 'FFFF9800', 'sort_order': 6},
      {'name': 'Salary', 'type': 'income', 'icon_name': 'work', 'color_hex': 'FF4CAF50', 'sort_order': 1},
      {'name': 'Freelance', 'type': 'income', 'icon_name': 'laptop', 'color_hex': 'FF8BC34A', 'sort_order': 2},
      {'name': 'Investments', 'type': 'income', 'icon_name': 'trending_up', 'color_hex': 'FF009688', 'sort_order': 3},
    ];
    for (final cat in defaultCategories) {
      await db.insert('categories', {
        ...cat,
        'created_at': nowStr,
      });
    }
  }

  Future<void> close() => db.close();

  // --- Minimal generic helpers used by repositories -----------------------

  Future<int> insert(String table, Map<String, Object?> values) async {
    final id = await db.insert(table, values);
    markChanged();
    return id;
  }

  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
  }) =>
      db.query(table, where: where, whereArgs: whereArgs, orderBy: orderBy);

  Future<int> update(String table, Map<String, Object?> values,
      {required String where, required List<Object?> whereArgs}) async {
    final count = await db.update(table, values, where: where, whereArgs: whereArgs);
    markChanged();
    return count;
  }

  Future<int> delete(String table,
      {required String where, required List<Object?> whereArgs}) async {
    final count = await db.delete(table, where: where, whereArgs: whereArgs);
    markChanged();
    return count;
  }

  /// Convenience re-exports of the typed row mappings so repositories can
  /// stay focused on SQL and not import every model.
  Wallet walletFromRow(Map<String, Object?> r) => Wallet.fromRow(r);
  Category categoryFromRow(Map<String, Object?> r) => Category.fromRow(r);
  model.Transaction transactionFromRow(Map<String, Object?> r) => model.Transaction.fromRow(r);
  Budget budgetFromRow(Map<String, Object?> r) => Budget.fromRow(r);
  RecurringSchedule recurringFromRow(Map<String, Object?> r) =>
      RecurringSchedule.fromRow(r);
  AppSettings settingsFromRow(Map<String, Object?> r) => AppSettings.fromRow(r);
}
