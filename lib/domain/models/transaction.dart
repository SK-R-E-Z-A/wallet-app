class Transaction {
  final int id;
  final String type; // 'income', 'expense', 'transfer_out', 'transfer_in'
  final int amountMinor; // always positive magnitude
  final DateTime date;
  final String currencyCode;
  final int walletId;
  final int? categoryId;
  final String? transferGroupId; // shared by the two legs of a transfer
  final String? note;

  Transaction({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.date,
    required this.currencyCode,
    required this.walletId,
    this.categoryId,
    this.transferGroupId,
    this.note,
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'type': type,
        'amount_minor': amountMinor,
        'date': date.toIso8601String(),
        'currency_code': currencyCode,
        'wallet_id': walletId,
        'category_id': categoryId,
        'transfer_group_id': transferGroupId,
        'note': note,
      };

  factory Transaction.fromRow(Map<String, Object?> row) => Transaction(
        id: row['id'] as int,
        type: row['type'] as String,
        amountMinor: row['amount_minor'] as int,
        date: DateTime.parse(row['date'] as String),
        currencyCode: row['currency_code'] as String,
        walletId: row['wallet_id'] as int,
        categoryId: row['category_id'] as int?,
        transferGroupId: row['transfer_group_id'] as String?,
        note: row['note'] as String?,
      );
}