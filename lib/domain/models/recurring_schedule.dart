class RecurringSchedule {
  final int id;
  final String name;
  final String frequency; // 'daily' | 'weekly' | 'biweekly' | 'monthly' | 'yearly'
  final int? amountMinor;
  final DateTime startDate;

  RecurringSchedule({
    required this.id,
    required this.name,
    required this.frequency,
    required this.amountMinor,
    required this.startDate,
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'name': name,
        'frequency': frequency,
        'amount_minor': amountMinor,
        'start_date': startDate.toIso8601String(),
      };

  factory RecurringSchedule.fromRow(Map<String, Object?> row) => RecurringSchedule(
        id: row['id'] as int,
        name: row['name'] as String,
        frequency: row['frequency'] as String,
        amountMinor: row['amount_minor'] as int?,
        startDate: DateTime.parse(row['start_date'] as String),
      );
}