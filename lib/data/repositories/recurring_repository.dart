import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/recurring_schedule.dart';

class RecurringRepository {
  final AppDatabase database;

  RecurringRepository(this.database);

  Future<List<RecurringSchedule>> getAll() async {
    final rows = await database.query('recurring_schedules', orderBy: 'start_date DESC');
    return rows.map(database.recurringFromRow).toList();
  }

  Future<int> create({
    required String name,
    required String frequency,
    int? amountMinor,
    required DateTime startDate,
    required String currencyCode,
  }) async {
    final schedule = RecurringSchedule(
      id: 0,
      name: name,
      frequency: frequency,
      amountMinor: amountMinor,
      startDate: startDate,
      currencyCode: currencyCode,
    );
    return await database.insert('recurring_schedules', schedule.toRow());
  }

  Future<void> update(RecurringSchedule schedule) async {
    await database.update(
      'recurring_schedules',
      schedule.toRow(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
  }

  Future<void> delete(int id) async {
    await database.delete(
      'recurring_schedules',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
