class RecurringSchedule {
  final int id;
  final String name;
  final String frequency; // 'daily' | 'weekly' | 'biweekly' | 'monthly' | 'yearly'
  final int? amountMinor;
  final DateTime startDate;
  final String currencyCode;

  RecurringSchedule({
    required this.id,
    required this.name,
    required this.frequency,
    required this.amountMinor,
    required this.startDate,
    required this.currencyCode,
  });

  Map<String, Object?> toRow() => {
        'id': id == 0 ? null : id,
        'name': name,
        'frequency': frequency,
        'amount_minor': amountMinor,
        'start_date': startDate.toIso8601String(),
        'currency_code': currencyCode,
      };

  factory RecurringSchedule.fromRow(Map<String, Object?> row) => RecurringSchedule(
        id: row['id'] as int,
        name: row['name'] as String,
        frequency: row['frequency'] as String,
        amountMinor: row['amount_minor'] as int?,
        startDate: DateTime.parse(row['start_date'] as String),
        currencyCode: row['currency_code'] as String,
      );
}