import 'dart:convert';

import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:wallet_app/data/database/app_database.dart';

/// Exports and restores everything except app settings and the AI key, which
/// is never in the database.
class BackupService {
  final AppDatabase database;

  BackupService(this.database);

  /// Backup section name to table, parents before children.
  static const _sections = {
    'wallets': 'wallets',
    'categories': 'categories',
    'budgets': 'budgets',
    'recurring': 'recurring_schedules',
    'transactions': 'transactions',
  };

  Future<String> export() async {
    final data = <String, Object?>{
      'version': 2,
      'exported_at': DateTime.now().toIso8601String(),
      for (final entry in _sections.entries) entry.key: await database.query(entry.value),
      'exchange_rates': await database.query('exchange_rates'),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Replaces all data. If anything fails, nothing changes.
  Future<void> restore(String json) async {
    final Object? data = jsonDecode(json);
    if (data is! Map<String, dynamic> || (data['version'] != 1 && data['version'] != 2)) {
      throw const FormatException('Not a Wallet App backup');
    }
    List<Map<String, Object?>> rows(String section) =>
        [for (final row in data[section] as List) Map<String, Object?>.from(row as Map)];

    await database.db.transaction((txn) async {
      for (final table in _sections.values.toList().reversed) {
        await txn.delete(table);
      }
      for (final entry in _sections.entries) {
        for (final row in rows(entry.key)) {
          await txn.insert(entry.value, row);
        }
      }
      // Version 1 backups have no rates; keep the current ones.
      if (data['exchange_rates'] != null) {
        for (final row in rows('exchange_rates')) {
          await txn.insert('exchange_rates', row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
    database.markChanged();
  }
}
