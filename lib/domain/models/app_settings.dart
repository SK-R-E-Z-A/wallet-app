class AppSettings {
  final int id;
  final String themeMode; // 'light', 'dark', 'system'
  final String baseCurrency; // display/reporting currency code
  final int firstDayOfWeek; // 1 = Monday ... 7 = Sunday

  AppSettings({
    required this.id,
    required this.themeMode,
    required this.baseCurrency,
    required this.firstDayOfWeek,
  });

  Map<String, Object?> toRow() => {
        'id': id,
        'theme_mode': themeMode,
        'base_currency': baseCurrency,
        'first_day_of_week': firstDayOfWeek,
      };

  factory AppSettings.fromRow(Map<String, Object?> row) => AppSettings(
        id: row['id'] as int,
        themeMode: row['theme_mode'] as String,
        baseCurrency: row['base_currency'] as String,
        firstDayOfWeek: row['first_day_of_week'] as int,
      );
}