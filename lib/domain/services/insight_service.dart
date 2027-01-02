import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/recurring_repository.dart';
import 'package:wallet_app/domain/models/recurring_schedule.dart';
import 'package:wallet_app/domain/services/summary_service.dart';

enum InsightLevel { info, warning, alert }

class Insight {
  final InsightLevel level;
  final String title;
  final String detail;
  const Insight(this.level, this.title, this.detail);
}

/// Finds things worth a look. Runs on the device without AI.
class InsightService {
  final AppDatabase database;

  InsightService(this.database);

  /// Most urgent first.
  Future<List<Insight>> compute(DateTime now) async {
    final insights = [
      ...await _budgets(now),
      ...await _unusualSpending(now),
      ...await _upcoming(now),
    ];
    return [
      for (final level in InsightLevel.values.reversed) ...insights.where((i) => i.level == level),
    ];
  }

  Future<List<Insight>> _budgets(DateTime now) async {
    final insights = <Insight>[];
    for (final status in await SummaryService(database).budgetStatuses(now)) {
      final target = status.budget.targetAmountMinor;
      if (target <= 0) continue;
      String money(int minor) => MoneyFormatter.format(minor, status.budget.currencyCode);
      final detail = '${money(status.spentMinor)} of ${money(target)} this month';
      if (status.spentMinor > target) {
        insights.add(Insight(InsightLevel.alert,
            '${status.budget.name} budget is over by ${money(status.spentMinor - target)}', detail));
      } else if (status.percent >= 80) {
        insights.add(Insight(
            InsightLevel.warning, '${status.budget.name} budget is ${status.percent}% used', detail));
      }
    }
    return insights;
  }

  /// Flags a category already above 1.5x its usual month. "Usual" is the
  /// average of the last 3 months that had spending, and needs at least 2.
  Future<List<Insight>> _unusualSpending(DateTime now) async {
    final summaries = SummaryService(database);
    Future<SpendingSummary> month(int offset) => summaries.spending(
          from: DateTime(now.year, now.month + offset),
          until: DateTime(now.year, now.month + offset + 1),
        );
    final history = <int?, List<int>>{};
    for (var offset = -3; offset < 0; offset++) {
      for (final total in (await month(offset)).expensesByCategory) {
        history.putIfAbsent(total.categoryId, () => []).add(total.amountMinor);
      }
    }
    final current = await month(0);
    final insights = <Insight>[];
    for (final total in current.expensesByCategory) {
      final past = history[total.categoryId] ?? const [];
      if (total.categoryId == null || past.length < 2) continue;
      final sum = past.reduce((a, b) => a + b);
      if (total.amountMinor * 2 * past.length <= sum * 3) continue;
      String money(int minor) => MoneyFormatter.format(minor, current.currency);
      insights.add(Insight(
        InsightLevel.warning,
        '${total.name} spending is higher than usual',
        '${money(total.amountMinor)} so far; usually ${money(sum ~/ past.length)} a month',
      ));
    }
    return insights;
  }

  Future<List<Insight>> _upcoming(DateTime now) async {
    final due = <(int, RecurringSchedule)>[];
    for (final schedule in await RecurringRepository(database).getAll()) {
      final days = _daysBetween(now, nextOccurrence(schedule, now));
      if (days <= 7) due.add((days, schedule));
    }
    due.sort((a, b) => a.$1.compareTo(b.$1));
    return [
      for (final (days, schedule) in due)
        Insight(
          InsightLevel.info,
          '${schedule.name} is due ${switch (days) { 0 => 'today', 1 => 'tomorrow', _ => 'in $days days' }}',
          schedule.amountMinor == null
              ? schedule.frequency
              : '${MoneyFormatter.format(schedule.amountMinor!, schedule.currencyCode)} · ${schedule.frequency}',
        ),
    ];
  }
}

// UTC so that days with a clock change still count as one day.
int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// The first due date on or after the day of [from].
DateTime nextOccurrence(RecurringSchedule schedule, DateTime from) {
  final start = DateTime(schedule.startDate.year, schedule.startDate.month, schedule.startDate.day);
  final today = DateTime(from.year, from.month, from.day);
  if (!start.isBefore(today)) return start;

  final stepDays = switch (schedule.frequency) { 'daily' => 1, 'weekly' => 7, 'biweekly' => 14, _ => 0 };
  if (stepDays > 0) {
    final elapsed = _daysBetween(start, today);
    final steps = (elapsed + stepDays - 1) ~/ stepDays;
    return DateTime(start.year, start.month, start.day + steps * stepDays);
  }

  final stepMonths = schedule.frequency == 'yearly' ? 12 : 1;
  final elapsedMonths = (today.year - start.year) * 12 + today.month - start.month;
  var steps = elapsedMonths ~/ stepMonths;
  while (true) {
    final candidate = _addMonths(start, steps * stepMonths);
    if (!candidate.isBefore(today)) return candidate;
    steps++;
  }
}

/// Counts from the original day, so the 31st becomes 28 February but goes back
/// to 31 March.
DateTime _addMonths(DateTime start, int months) {
  final lastDay = DateTime(start.year, start.month + months + 1, 0).day;
  return DateTime(start.year, start.month + months, start.day > lastDay ? lastDay : start.day);
}
