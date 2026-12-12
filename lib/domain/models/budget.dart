class Budget {
  final int id;
  final String name;
  final int targetAmountMinor; // target in minor units (integer)
  final String lineItemsJson; // JSON string of line items

  Budget({
    required this.id,
    required this.name,
    required this.targetAmountMinor,
    this.lineItemsJson = '[]',
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'name': name,
        'target_amount_minor': targetAmountMinor,
        'line_items_json': lineItemsJson,
      };

  factory Budget.fromRow(Map<String, Object?> row) => Budget(
        id: row['id'] as int,
        name: row['name'] as String,
        targetAmountMinor: row['target_amount_minor'] as int,
        lineItemsJson: row['line_items_json'] as String,
      );
}