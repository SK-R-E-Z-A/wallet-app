import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:wallet_app/core/currency/currency_converter.dart';
import 'package:wallet_app/data/database/app_database.dart';

class RateRepository {
  final AppDatabase database;

  RateRepository(this.database);

  /// Millionths of a currency unit per 1 USD, by currency code.
  Future<Map<String, int>> getAll() async {
    final rows = await database.query('exchange_rates');
    return {for (final r in rows) r['currency_code'] as String: r['micros_per_usd'] as int};
  }

  Future<CurrencyConverter> getConverter() async => CurrencyConverter(await getAll());

  Future<void> setRate(String currencyCode, int microsPerUsd) async {
    await database.db.insert(
      'exchange_rates',
      {'currency_code': currencyCode, 'micros_per_usd': microsPerUsd},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    database.markChanged();
  }
}
