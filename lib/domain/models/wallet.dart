class Wallet {
  final int id;
  final String name;
  final int openingBalanceMinor;
  final String currencyCode;
  final int sortOrder;
  final DateTime createdAt;

  Wallet({
    required this.id,
    required this.name,
    required this.openingBalanceMinor,
    required this.currencyCode,
    required this.sortOrder,
    required this.createdAt,
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'name': name,
        'opening_balance_minor': openingBalanceMinor,
        'currency_code': currencyCode,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
      };

  factory Wallet.fromRow(Map<String, Object?> row) => Wallet(
        id: row['id'] as int,
        name: row['name'] as String,
        openingBalanceMinor: row['opening_balance_minor'] as int,
        currencyCode: row['currency_code'] as String,
        sortOrder: row['sort_order'] as int,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
}