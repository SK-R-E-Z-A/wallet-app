import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/constants/app_constants.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/services/summary_service.dart';

class BudgetsScreen extends StatefulWidget {
  final AppDatabase database;
  const BudgetsScreen({super.key, required this.database});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  late final BudgetRepository _repo;
  List<BudgetStatus> _budgets = [];

  @override
  void initState() {
    super.initState();
    _repo = BudgetRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final budgets = await SummaryService(widget.database).budgetStatuses(DateTime.now());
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
                  title: Text('${b.budget.name} · ${b.categoryName ?? 'All spending'}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${MoneyFormatter.format(b.spentMinor, b.budget.currencyCode)} of '
                          '${MoneyFormatter.format(b.budget.targetAmountMinor, b.budget.currencyCode)} this month'),
                      if (b.missingRates.isNotEmpty)
                        Text('Not counted, no exchange rate: ${b.missingRates.join(', ')}'),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: (b.percent / 100).clamp(0, 1).toDouble(),
                        color: b.percent >= 100 ? theme.colorScheme.error : null,
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(b.budget.id),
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
  List<Category> _categories = [];
  int? _categoryId;
  String? _currency; // null until settings load
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final categories = await CategoryRepository(widget.database).getByType('expense');
    final settings = await SettingsRepository(widget.database).get();
    if (!mounted) return;
    setState(() {
      _categories = categories;
      _currency = settings.baseCurrency;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final currency = _currency;
    if (currency == null) return;
    final name = _name.text.trim();
    final target = MoneyFormatter.parseMinor(_target.text, currency);
    if (name.isEmpty || target == null || target <= 0) {
      setState(() => _error = 'Enter a name and an amount above zero');
      return;
    }
    await BudgetRepository(widget.database).create(
      name: name,
      targetAmountMinor: target,
      currencyCode: currency,
      categoryId: _categoryId,
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New monthly budget'),
      content: _currency == null
          ? const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All spending')),
                      for (final c in _categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _target,
                    decoration: const InputDecoration(labelText: 'Monthly limit'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: const InputDecoration(labelText: 'Currency'),
                    items: [
                      for (final c in kSupportedCurrencies) DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setState(() => _currency = v ?? _currency),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                ],
              ),
            ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
