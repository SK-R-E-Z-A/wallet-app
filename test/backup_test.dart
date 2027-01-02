import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_app/data/backup_service.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/recurring_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';

import 'helpers.dart';

void main() {
  setUpAll(initTestDatabaseFactory);

  test('a backup restores into another database', () async {
    final source = await openTestDatabase();
    final wallet = await WalletRepository(source)
        .create(name: 'Cash', openingBalanceMinor: 1000, currencyCode: 'MYR');
    final food = (await CategoryRepository(source).getAll()).first;
    await TransactionRepository(source).addExpense(
        walletId: wallet, categoryId: food.id, amountMinor: 200, date: DateTime(2027), currencyCode: 'MYR');
    await BudgetRepository(source)
        .create(name: 'Food', targetAmountMinor: 500, currencyCode: 'MYR', categoryId: food.id);
    await RateRepository(source).setRate('MYR', 5000000);

    final target = await openTestDatabase();
    await BackupService(target).restore(await BackupService(source).export());

    expect(await WalletRepository(target).getBalance(wallet), 800);
    final budget = (await BudgetRepository(target).getAll()).single;
    expect(budget.categoryId, food.id);
    expect(budget.currencyCode, 'MYR');
    expect((await RateRepository(target).getAll())['MYR'], 5000000);
  });

  test('a version 1 backup still restores', () async {
    final db = await openTestDatabase();
    await BackupService(db).restore(jsonEncode({
      'version': 1,
      'wallets': <Object>[],
      'categories': <Object>[],
      'transactions': <Object>[],
      'budgets': [
        {'id': 1, 'name': 'Old', 'target_amount_minor': 100, 'line_items_json': '[]'}
      ],
      'recurring': [
        {'id': 1, 'name': 'Rent', 'frequency': 'monthly', 'amount_minor': 1, 'start_date': '2026-01-01T00:00:00.000'}
      ],
    }));
    expect((await BudgetRepository(db).getAll()).single.currencyCode, 'USD');
    expect((await RecurringRepository(db).getAll()).single.name, 'Rent');
    expect((await RateRepository(db).getAll())['MYR'], 4180000);
  });

  test('a broken backup changes nothing', () async {
    final db = await openTestDatabase();
    await WalletRepository(db).create(name: 'Cash', openingBalanceMinor: 1, currencyCode: 'USD');
    await expectLater(
      BackupService(db).restore('{"version": 2, "wallets": [{"nope": 1}], "categories": []}'),
      throwsA(anything),
    );
    expect((await WalletRepository(db).getAll()).single.name, 'Cash');
  });
}
