class Budget {
  final int id;
  final String name;
  final int targetAmountMinor; // target in minor units (integer)
  final String lineItemsJson; // JSON string of line items
  final int? categoryId; // expense category the budget tracks; null = all spending
  final String currencyCode;

  Budget({
    required this.id,
    required this.name,
    required this.targetAmountMinor,
    this.lineItemsJson = '[]',
    this.categoryId,
    required this.currencyCode,
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'name': name,
        'target_amount_minor': targetAmountMinor,
        'line_items_json': lineItemsJson,
        'category_id': categoryId,
        'currency_code': currencyCode,
      };

  factory Budget.fromRow(Map<String, Object?> row) => Budget(
        id: row['id'] as int,
        name: row['name'] as String,
        targetAmountMinor: row['target_amount_minor'] as int,
        lineItemsJson: row['line_items_json'] as String,
        categoryId: row['category_id'] as int?,
        currencyCode: row['currency_code'] as String,
      );
}