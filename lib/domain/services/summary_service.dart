import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/budget.dart';
import 'package:wallet_app/domain/models/wallet.dart';

class CategoryTotal {
  final int? categoryId;
  final String name;
  final int amountMinor;
  const CategoryTotal(this.categoryId, this.name, this.amountMinor);
}

class SpendingSummary {
  final String currency;
  final int incomeMinor;
  final int expenseMinor;

  /// Largest first.
  final List<CategoryTotal> expensesByCategory;

  /// Currencies left out of the totals because they have no exchange rate.
  final Set<String> missingRates;

  const SpendingSummary({
    required this.currency,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.expensesByCategory,
    required this.missingRates,
  });
}

class WalletBalance {
  final Wallet wallet;
  final int balanceMinor;
  final int? convertedMinor; // null when there is no exchange rate
  const WalletBalance(this.wallet, this.balanceMinor, this.convertedMinor);
}

class BalanceSummary {
  final String currency;
  final int totalMinor;
  final List<WalletBalance> wallets;
  final Set<String> missingRates;
  const BalanceSummary(this.currency, this.totalMinor, this.wallets, this.missingRates);
}

class BudgetStatus {
  final Budget budget;
  final String? categoryName; // null = all spending
  final int spentMinor; // this month, in the budget's currency
  final Set<String> missingRates;
  const BudgetStatus(this.budget, this.categoryName, this.spentMinor, this.missingRates);

  int get percent => budget.targetAmountMinor <= 0 ? 0 : spentMinor * 100 ~/ budget.targetAmountMinor;
}

/// Adds up money. Every total shown in the app or given to the AI comes from here.
class SummaryService {
  final AppDatabase database;

  SummaryService(this.database);

  /// Totals from [from] up to but not including [until]. Transfers between
  /// wallets are neither income nor spending, so they are left out.
  Future<SpendingSummary> spending({
    required DateTime from,
    required DateTime until,
    int? categoryId,
    int? walletId,
    String? currency,
  }) async {
    final target = currency ?? (await SettingsRepository(database).get()).baseCurrency;
    final converter = await RateRepository(database).getConverter();
    final rows = await database.db.rawQuery('''
      SELECT t.type, t.category_id, c.name AS category_name, t.currency_code,
             SUM(t.amount_minor) AS total
      FROM transactions t LEFT JOIN categories c ON c.id = t.category_id
      WHERE t.type IN ('income', 'expense') AND t.date >= ? AND t.date < ?
        ${categoryId == null ? '' : 'AND t.category_id = ?'}
        ${walletId == null ? '' : 'AND t.wallet_id = ?'}
      GROUP BY t.type, t.category_id, t.currency_code
    ''', [from.toIso8601String(), until.toIso8601String(), if (categoryId != null) categoryId, if (walletId != null) walletId]);

    var income = 0;
    var expense = 0;
    final byCategory = <int?, CategoryTotal>{};
    final missing = <String>{};
    for (final row in rows) {
      final code = row['currency_code'] as String;
      final amount = converter.convert(row['total'] as int, code, target);
      if (amount == null) {
        missing.add(code);
      } else if (row['type'] == 'income') {
        income += amount;
      } else {
        expense += amount;
        final id = row['category_id'] as int?;
        final name = row['category_name'] as String? ?? 'Uncategorised';
        byCategory[id] = CategoryTotal(id, name, (byCategory[id]?.amountMinor ?? 0) + amount);
      }
    }
    return SpendingSummary(
      currency: target,
      incomeMinor: income,
      expenseMinor: expense,
      expensesByCategory: byCategory.values.toList()
        ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor)),
      missingRates: missing,
    );
  }

  Future<BalanceSummary> balances() async {
    final base = (await SettingsRepository(database).get()).baseCurrency;
    final converter = await RateRepository(database).getConverter();
    final repository = WalletRepository(database);
    var total = 0;
    final wallets = <WalletBalance>[];
    final missing = <String>{};
    for (final wallet in await repository.getAll()) {
      final balance = await repository.getBalance(wallet.id);
      final converted = converter.convert(balance, wallet.currencyCode, base);
      if (converted == null) {
        missing.add(wallet.currencyCode);
      } else {
        total += converted;
      }
      wallets.add(WalletBalance(wallet, balance, converted));
    }
    return BalanceSummary(base, total, wallets, missing);
  }

  /// Budgets run per calendar month.
  Future<List<BudgetStatus>> budgetStatuses(DateTime now) async {
    final statuses = <BudgetStatus>[];
    final categories = {
      for (final c in await database.query('categories')) c['id'] as int: c['name'] as String,
    };
    for (final budget in await BudgetRepository(database).getAll()) {
      final summary = await spending(
        from: DateTime(now.year, now.month),
        until: DateTime(now.year, now.month + 1),
        categoryId: budget.categoryId,
        currency: budget.currencyCode,
      );
      statuses.add(BudgetStatus(
          budget, categories[budget.categoryId], summary.expenseMinor, summary.missingRates));
    }
    return statuses;
  }
}
