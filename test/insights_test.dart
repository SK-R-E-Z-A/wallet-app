import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/recurring_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/recurring_schedule.dart';
import 'package:wallet_app/domain/services/insight_service.dart';
import 'package:wallet_app/domain/services/summary_service.dart';

import 'helpers.dart';

void main() {
  setUpAll(initTestDatabaseFactory);

  final now = DateTime(2027, 4, 15, 12);
  late AppDatabase db;
  late int wallet;
  late int food;
  late int home;

  setUp(() async {
    db = await openTestDatabase();
    wallet = await WalletRepository(db).create(name: 'Cash', openingBalanceMinor: 0, currencyCode: 'USD');
    final categories = await CategoryRepository(db).getAll();
    food = categories.firstWhere((c) => c.name == 'Food & Drinks').id;
    home = categories.firstWhere((c) => c.name == 'Housing').id;
  });

  Future<void> spend(int amount, DateTime date, {int? category, String currency = 'USD'}) =>
      TransactionRepository(db).addExpense(
          walletId: wallet,
          categoryId: category ?? food,
          amountMinor: amount,
          date: date,
          currencyCode: currency);

  Future<List<String>> titles() async =>
      [for (final i in await InsightService(db).compute(now)) i.title];

  test('spending covers the exact range, filters, and converts', () async {
    await spend(100, DateTime(2027, 3, 31, 23, 59));
    await spend(200, DateTime(2027, 4, 1));
    await spend(418, DateTime(2027, 4, 30, 23, 59), currency: 'MYR');
    await spend(50, DateTime(2027, 4, 2), category: home);
    await spend(999, DateTime(2027, 5, 1));
    final service = SummaryService(db);
    final april = (from: DateTime(2027, 4), until: DateTime(2027, 5));
    final all = await service.spending(from: april.from, until: april.until);
    expect(all.expenseMinor, 350);
    expect([for (final c in all.expensesByCategory) (c.name, c.amountMinor)],
        [('Food & Drinks', 300), ('Housing', 50)]);
    final onlyHome = await service.spending(from: april.from, until: april.until, categoryId: home);
    expect(onlyHome.expenseMinor, 50);
  });

  test('a currency without a rate is reported, not counted as zero', () async {
    await spend(100, now, currency: 'XXX');
    final summary =
        await SummaryService(db).spending(from: DateTime(2027, 4), until: DateTime(2027, 5));
    expect(summary.expenseMinor, 0);
    expect(summary.missingRates, {'XXX'});
  });

  test('budget warnings start at 80% and turn to alerts above 100%', () async {
    await BudgetRepository(db)
        .create(name: 'Food', targetAmountMinor: 1000, currencyCode: 'USD', categoryId: food);
    await spend(5000, now, category: home);
    await spend(799, now);
    expect(await titles(), isEmpty);
    await spend(1, now);
    expect(await titles(), ['Food budget is 80% used']);
    await spend(200, now);
    expect(await titles(), ['Food budget is 100% used']);
    await spend(50, now);
    expect(await titles(), [r'Food budget is over by $0.50']);
  });

  test('unusual spending needs two past months and more than 1.5x', () async {
    await spend(1000, DateTime(2027, 2, 10));
    await spend(3000, now);
    expect(await titles(), isEmpty);
    await spend(3000, DateTime(2027, 3, 10));
    expect(await titles(), isEmpty); // average 2000, limit 3000
    await spend(1, now);
    expect(await titles(), ['Food & Drinks spending is higher than usual']);
  });

  test('recurring payments show when due within 7 days', () async {
    final repo = RecurringRepository(db);
    Future<void> add(String name, int day) => repo.create(
        name: name, frequency: 'monthly', amountMinor: 100, startDate: DateTime(2027, 1, day), currencyCode: 'USD');
    await add('Far', 23);
    await add('Week', 22);
    await add('Today', 15);
    await add('Past', 14);
    expect(await titles(), ['Today is due today', 'Week is due in 7 days']);
  });

  test('next occurrence', () {
    DateTime next(String frequency, DateTime start, DateTime from) => nextOccurrence(
        RecurringSchedule(
            id: 1, name: 'x', frequency: frequency, amountMinor: 1, startDate: start, currencyCode: 'USD'),
        from);
    final jan31 = DateTime(2027, 1, 31);
    expect(next('monthly', jan31, DateTime(2027, 2, 1)), DateTime(2027, 2, 28));
    expect(next('monthly', jan31, DateTime(2027, 3, 1)), DateTime(2027, 3, 31));
    expect(next('monthly', DateTime(2027, 1, 5), DateTime(2027, 1, 6)), DateTime(2027, 2, 5));
    expect(next('yearly', DateTime(2024, 2, 29), DateTime(2027, 1, 1)), DateTime(2027, 2, 28));
    expect(next('yearly', DateTime(2024, 1, 1), DateTime(2027, 1, 2)), DateTime(2028));
    expect(next('weekly', DateTime(2027, 1, 1), DateTime(2027, 1, 9)), DateTime(2027, 1, 15));
    expect(next('biweekly', DateTime(2027, 1, 1), DateTime(2027, 1, 15, 18)), DateTime(2027, 1, 15));
    expect(next('daily', DateTime(2027, 1, 1), DateTime(2027, 6, 9, 23)), DateTime(2027, 6, 9));
    expect(next('monthly', DateTime(2028), DateTime(2027)), DateTime(2028));
  });
}
