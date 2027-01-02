import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/budget.dart';

class BudgetRepository {
  final AppDatabase database;

  BudgetRepository(this.database);

  Future<List<Budget>> getAll() async {
    final rows = await database.query('budgets', orderBy: 'id DESC');
    return rows.map(database.budgetFromRow).toList();
  }

  Future<int> create({
    required String name,
    required int targetAmountMinor,
    required String currencyCode,
    int? categoryId,
    String lineItemsJson = '[]',
  }) async {
    final budget = Budget(
      id: 0,
      name: name,
      targetAmountMinor: targetAmountMinor,
      lineItemsJson: lineItemsJson,
      categoryId: categoryId,
      currencyCode: currencyCode,
    );
    return await database.insert('budgets', budget.toRow());
  }

  Future<void> update(Budget budget) async {
    await database.update(
      'budgets',
      budget.toRow(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  Future<void> delete(int id) async {
    await database.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
