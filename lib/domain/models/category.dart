class Category {
  final int id;
  final String name;
  final String type; // 'income', 'expense', 'transfer'
  final String iconName;
  final String colorHex;
  final int sortOrder;
  final DateTime createdAt;

  Category({
    required this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorHex,
    required this.sortOrder,
    required this.createdAt,
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'name': name,
        'type': type,
        'icon_name': iconName,
        'color_hex': colorHex,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
      };

  factory Category.fromRow(Map<String, Object?> row) => Category(
        id: row['id'] as int,
        name: row['name'] as String,
        type: row['type'] as String,
        iconName: row['icon_name'] as String,
        colorHex: row['color_hex'] as String,
        sortOrder: row['sort_order'] as int,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
}