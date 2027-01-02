import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/models/transaction_draft.dart';
import 'package:wallet_app/domain/models/wallet.dart';

class AddTransactionDialog extends StatefulWidget {
  final AppDatabase database;

  /// Fills in the form, for editing a draft from the assistant.
  final TransactionDraft? draft;
  const AddTransactionDialog({super.key, required this.database, this.draft});

  @override
  State<AddTransactionDialog> createState() => _AddTransactionDialogState();
}

class _AddTransactionDialogState extends State<AddTransactionDialog> {
  String _type = 'expense';
  Wallet? _selectedWallet;
  Wallet? _selectedToWallet;
  Category? _selectedCategory;
  List<Wallet> _wallets = [];
  List<Category> _categories = [];
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _error;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    if (draft != null) {
      _type = draft.type;
      _date = draft.date;
      _amountController.text =
          MoneyFormatter.formatPlain(draft.amountMinor, draft.wallet.currencyCode);
      _noteController.text = draft.note ?? '';
    }
    _loadData();
  }

  Future<void> _loadData() async {
    final wallets = await WalletRepository(widget.database).getAll();
    final categories = await CategoryRepository(widget.database).getAll();
    if (!mounted) return;
    setState(() {
      _wallets = wallets;
      _categories = categories;
      final draft = widget.draft;
      _selectedWallet =
          wallets.where((w) => w.id == draft?.wallet.id).firstOrNull ?? wallets.firstOrNull;
      _selectedToWallet = wallets.where((w) => w.id == draft?.toWallet?.id).firstOrNull ??
          wallets.where((w) => w.id != _selectedWallet?.id).firstOrNull;
      final usable = categories.where((c) => c.type == _type);
      _selectedCategory =
          usable.where((c) => c.id == draft?.category?.id).firstOrNull ?? usable.firstOrNull;
    });
  }

  Future<void> _save() async {
    final amountMinor = MoneyFormatter.parseMinor(_amountController.text, _selectedWallet?.currencyCode ?? 'USD');
    if (amountMinor == null || amountMinor <= 0) {
      setState(() => _error = 'Invalid amount');
      return;
    }
    if (_selectedWallet == null) {
      setState(() => _error = 'Select a wallet');
      return;
    }

    if (_type == 'transfer' && (_selectedToWallet == null || _selectedToWallet!.id == _selectedWallet!.id)) {
      setState(() => _error = 'Select a different target wallet');
      return;
    }
    if (_type != 'transfer' && _selectedCategory == null) {
      setState(() => _error = 'Select a category');
      return;
    }
    if (_saving) return;
    _saving = true;
    final note = _noteController.text.trim();
    try {
      await TransactionDraft(
        type: _type,
        wallet: _selectedWallet!,
        toWallet: _type == 'transfer' ? _selectedToWallet : null,
        category: _type == 'transfer' ? null : _selectedCategory,
        amountMinor: amountMinor,
        date: _date,
        note: note.isEmpty ? null : note,
      ).save(widget.database);
    } catch (e) {
      _saving = false;
      if (mounted) setState(() => _error = e is DraftException ? e.message : 'Could not save this transaction');
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  void _setType(String type) => setState(() {
        _type = type;
        // The old category belongs to the other type.
        _selectedCategory = _categories.where((c) => c.type == type).firstOrNull;
      });

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.draft == null ? 'Add Transaction' : 'Edit Transaction'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'expense', label: Text('Expense')),
                ButtonSegment(value: 'income', label: Text('Income')),
                ButtonSegment(value: 'transfer', label: Text('Transfer')),
              ],
              selected: {_type},
              onSelectionChanged: (val) => _setType(val.first),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Wallet>(
              key: ValueKey('wallet${_wallets.length}'),
              initialValue: _selectedWallet,
              decoration: InputDecoration(labelText: _type == 'transfer' ? 'From Wallet' : 'Wallet'),
              items: _wallets.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
              onChanged: (w) => setState(() => _selectedWallet = w),
            ),
            if (_type == 'transfer') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Wallet>(
                key: ValueKey('to${_wallets.length}'),
                initialValue: _selectedToWallet,
                decoration: const InputDecoration(labelText: 'To Wallet'),
                items: _wallets.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
                onChanged: (w) => setState(() => _selectedToWallet = w),
              ),
            ] else ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Category>(
                key: ValueKey('category$_type${_categories.length}'),
                initialValue: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .where((c) => c.type == _type)
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                    .toList(),
                onChanged: (c) => setState(() => _selectedCategory = c),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              decoration: InputDecoration(
                labelText: 'Amount',
                suffixText: _selectedWallet?.currencyCode,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Date'),
              subtitle: Text(DateFormat.yMMMd().format(_date)),
              onTap: _pickDate,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
