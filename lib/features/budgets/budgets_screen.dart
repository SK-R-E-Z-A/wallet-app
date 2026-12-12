import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/domain/models/budget.dart';

class BudgetsScreen extends StatefulWidget {
  final AppDatabase database;
  const BudgetsScreen({super.key, required this.database});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  late final BudgetRepository _repo;
  List<Budget> _budgets = [];

  @override
  void initState() {
    super.initState();
    _repo = BudgetRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final budgets = await _repo.getAll();
    if (!mounted) return;
    setState(() => _budgets = budgets);
  }

  Future<void> _add() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _BudgetDialog(database: widget.database),
    );
    if (result == true && mounted) _load();
  }

  Future<void> _delete(int id) async {
    await _repo.delete(id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Budgets', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          ..._budgets.map((b) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(b.name),
                  subtitle: Text(
                    'Target: ${MoneyFormatter.format(b.targetAmountMinor, 'USD')}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(b.id),
                  ),
                ),
              )),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Add budget'),
          ),
        ],
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  final AppDatabase database;
  const _BudgetDialog({required this.database});

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _name = TextEditingController();
  final _target = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final target = MoneyFormatter.parseMinor(_target.text, 'USD');
    if (name.isEmpty || target == null) return;
    final repo = BudgetRepository(widget.database);
    await repo.create(name: name, targetAmountMinor: target);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New budget'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          TextField(
            controller: _target,
            decoration: const InputDecoration(labelText: 'Target amount'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
