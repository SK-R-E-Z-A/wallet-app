import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/wallet.dart';

class WalletRepository {
  final AppDatabase database;

  WalletRepository(this.database);

  Future<List<Wallet>> getAll() async {
    final rows = await database.query('wallets', orderBy: 'sort_order ASC, name ASC');
    return rows.map(database.walletFromRow).toList();
  }

  Future<Wallet?> getById(int id) async {
    final rows = await database.query('wallets', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return database.walletFromRow(rows.first);
  }

  Future<int> create({
    required String name,
    required int openingBalanceMinor,
    required String currencyCode,
    int sortOrder = 0,
  }) async {
    final wallet = Wallet(
      id: 0,
      name: name,
      openingBalanceMinor: openingBalanceMinor,
      currencyCode: currencyCode,
      sortOrder: sortOrder,
      createdAt: DateTime.now(),
    );
    return await database.insert('wallets', wallet.toRow());
  }

  Future<void> update(Wallet wallet) async {
    await database.update(
      'wallets',
      wallet.toRow(),
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
  }

  Future<void> delete(int id) async {
    await database.delete(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Computes the current balance of a wallet in minor units:
  /// opening_balance + income - expenses + incoming_transfers - outgoing_transfers.
  Future<int> getBalance(int walletId) async {
    final wallet = await getById(walletId);
    if (wallet == null) return 0;

    final rows = await database.db.rawQuery('''
      SELECT COALESCE(SUM(CASE
          WHEN type = 'income' THEN amount_minor
          WHEN type = 'expense' THEN -amount_minor
          WHEN type = 'transfer_in' THEN amount_minor
          WHEN type = 'transfer_out' THEN -amount_minor
          ELSE 0
        END), 0) AS net
      FROM transactions
      WHERE wallet_id = ?
    ''', [walletId]);

    final net = rows.first.values.first as int;
    return wallet.openingBalanceMinor + net;
  }
}
