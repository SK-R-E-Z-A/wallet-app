import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/constants/app_constants.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/recurring_repository.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/domain/models/recurring_schedule.dart';
import 'package:wallet_app/domain/services/insight_service.dart';

class RecurringScreen extends StatefulWidget {
  final AppDatabase database;
  const RecurringScreen({super.key, required this.database});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  late final RecurringRepository _repo;
  List<RecurringSchedule> _schedules = [];

  @override
  void initState() {
    super.initState();
    _repo = RecurringRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final schedules = await _repo.getAll();
    if (!mounted) return;
    setState(() => _schedules = schedules);
  }

  Future<void> _add() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ScheduleDialog(database: widget.database),
    );
    if (result == true && mounted) _load();
  }

  Future<void> _delete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete recurring item?'),
        content: const Text('Are you sure you want to remove this item?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await _repo.delete(id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Recurring Items', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          ..._schedules.map((s) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(s.name),
                  subtitle: Text(
                    [
                      s.frequency,
                      if (s.amountMinor != null) MoneyFormatter.format(s.amountMinor!, s.currencyCode),
                      'next ${DateFormat.yMMMd().format(nextOccurrence(s, DateTime.now()))}',
                    ].join(' • '),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(s.id),
                  ),
                ),
              )),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Add recurring item'),
          ),
        ],
      ),
    );
  }
}

class _ScheduleDialog extends StatefulWidget {
  final AppDatabase database;
  const _ScheduleDialog({required this.database});

  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  String _frequency = 'monthly';
  String? _currency; // null until settings load
  DateTime _firstDue = DateTime.now();

  @override
  void initState() {
    super.initState();
    SettingsRepository(widget.database).get().then((s) {
      if (mounted) setState(() => _currency = s.baseCurrency);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstDue,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _firstDue = picked);
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final currency = _currency;
    if (name.isEmpty || currency == null) return;
    final amount = MoneyFormatter.parseMinor(_amount.text, currency);
    final repo = RecurringRepository(widget.database);
    await repo.create(
      name: name,
      frequency: _frequency,
      amountMinor: amount,
      startDate: _firstDue,
      currencyCode: currency,
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New recurring item'),
      content: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _frequency,
            decoration: const InputDecoration(labelText: 'Frequency'),
            items: const [
              DropdownMenuItem(value: 'daily', child: Text('Daily')),
              DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
              DropdownMenuItem(value: 'biweekly', child: Text('Biweekly')),
              DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
              DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
            ],
            onChanged: (v) => setState(() => _frequency = v ?? 'monthly'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            decoration: const InputDecoration(labelText: 'Amount (optional)'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 12),
          if (_currency != null)
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: const InputDecoration(labelText: 'Currency'),
              items: [for (final c in kSupportedCurrencies) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _currency = v ?? _currency),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: const Text('First due date'),
            subtitle: Text(DateFormat.yMMMd().format(_firstDue)),
            onTap: _pickDate,
          ),
        ],
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
