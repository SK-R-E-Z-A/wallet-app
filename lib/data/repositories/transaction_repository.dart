import 'package:uuid/uuid.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/transaction.dart' as model;

class TransactionRepository {
  final AppDatabase database;
  static const _uuid = Uuid();

  TransactionRepository(this.database);

  Future<List<model.Transaction>> getAll({int limit = 100, int offset = 0}) async {
    final rows = await database.db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(database.transactionFromRow).toList();
  }

  Future<List<model.Transaction>> getByWallet(int walletId) async {
    final rows = await database.query(
      'transactions',
      where: 'wallet_id = ?',
      whereArgs: [walletId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(database.transactionFromRow).toList();
  }

  Future<int> addIncome({
    required int walletId,
    required int categoryId,
    required int amountMinor,
    required DateTime date,
    required String currencyCode,
    String? note,
  }) async {
    final tx = model.Transaction(
      id: 0,
      type: 'income',
      amountMinor: amountMinor,
      date: date,
      currencyCode: currencyCode,
      walletId: walletId,
      categoryId: categoryId,
      note: note,
    );
    return await database.insert('transactions', tx.toRow());
  }

  Future<int> addExpense({
    required int walletId,
    required int categoryId,
    required int amountMinor,
    required DateTime date,
    required String currencyCode,
    String? note,
  }) async {
    final tx = model.Transaction(
      id: 0,
      type: 'expense',
      amountMinor: amountMinor,
      date: date,
      currencyCode: currencyCode,
      walletId: walletId,
      categoryId: categoryId,
      note: note,
    );
    return await database.insert('transactions', tx.toRow());
  }

  /// Atomic transfer between two wallets. Inserts two linked rows (transfer_out
  /// and transfer_in) sharing a [transferGroupId] inside a single database transaction. When the
  /// wallets use different currencies, pass the received amount and currency.
  Future<void> addTransfer({
    required int fromWalletId,
    required int toWalletId,
    required int amountMinor,
    required DateTime date,
    required String currencyCode,
    int? toAmountMinor,
    String? toCurrencyCode,
    String? note,
  }) async {
    final groupId = _uuid.v4();
    await database.db.transaction((txn) async {
      await txn.insert('transactions', {
        'type': 'transfer_out',
        'amount_minor': amountMinor,
        'date': date.toIso8601String(),
        'currency_code': currencyCode,
        'wallet_id': fromWalletId,
        'category_id': null,
        'transfer_group_id': groupId,
        'note': note,
      });

      await txn.insert('transactions', {
        'type': 'transfer_in',
        'amount_minor': toAmountMinor ?? amountMinor,
        'date': date.toIso8601String(),
        'currency_code': toCurrencyCode ?? currencyCode,
        'wallet_id': toWalletId,
        'category_id': null,
        'transfer_group_id': groupId,
        'note': note,
      });
    });
    database.markChanged();
  }

  Future<void> delete(int id) async {
    final rows = await database.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final tx = database.transactionFromRow(rows.first);

    // If it's part of a transfer group, delete both legs atomically.
    if (tx.transferGroupId != null) {
      await database.db.transaction((txn) async {
        await txn.delete(
          'transactions',
          where: 'transfer_group_id = ?',
          whereArgs: [tx.transferGroupId],
        );
      });
      database.markChanged();
    } else {
      await database.delete('transactions', where: 'id = ?', whereArgs: [id]);
    }
  }
}
