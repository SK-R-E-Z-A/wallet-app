import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/app_settings.dart';

/// App settings are stored as a single row (id = 1) in `app_settings`.
/// The row is seeded at database creation; [get] just reads it.
class SettingsRepository {
  final AppDatabase database;
  static const _rowId = 1;

  SettingsRepository(this.database);

  Future<AppSettings> get() async {
    final rows = await database.query(
      'app_settings',
      where: 'id = ?',
      whereArgs: [_rowId],
    );
    if (rows.isNotEmpty) return database.settingsFromRow(rows.first);

    // Defensive fallback: DB opened with a pre-seeded schema should always
    // have this row, but re-seed it if a future migration ever drops it.
    final defaults = AppSettings(
      id: _rowId,
      themeMode: 'system',
      baseCurrency: 'USD',
      firstDayOfWeek: 1,
    );
    await database.db.insert(
      'app_settings',
      defaults.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return defaults;
  }

  Future<void> update(AppSettings settings) async {
    await database.db.insert(
      'app_settings',
      settings.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    database.markChanged();
  }
}
