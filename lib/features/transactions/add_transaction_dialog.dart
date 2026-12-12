import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/models/wallet.dart';

class AddTransactionDialog extends StatefulWidget {
  final AppDatabase database;
  const AddTransactionDialog({super.key, required this.database});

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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final wallets = await WalletRepository(widget.database).getAll();
    final categories = await CategoryRepository(widget.database).getAll();
    if (!mounted) return;
    setState(() {
      _wallets = wallets;
      _categories = categories;
      if (wallets.isNotEmpty) {
        _selectedWallet = wallets.first;
        if (wallets.length > 1) _selectedToWallet = wallets[1];
      }
      if (categories.isNotEmpty) _selectedCategory = categories.first;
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

    final txRepo = TransactionRepository(widget.database);
    final currency = _selectedWallet!.currencyCode;
    final now = DateTime.now();

    if (_type == 'expense') {
      if (_selectedCategory == null) {
        setState(() => _error = 'Select a category');
        return;
      }
      await txRepo.addExpense(
        walletId: _selectedWallet!.id,
        categoryId: _selectedCategory!.id,
        amountMinor: amountMinor,
        date: now,
        currencyCode: currency,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      );
    } else if (_type == 'income') {
      if (_selectedCategory == null) {
        setState(() => _error = 'Select a category');
        return;
      }
      await txRepo.addIncome(
        walletId: _selectedWallet!.id,
        categoryId: _selectedCategory!.id,
        amountMinor: amountMinor,
        date: now,
        currencyCode: currency,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      );
    } else if (_type == 'transfer') {
      if (_selectedToWallet == null || _selectedToWallet!.id == _selectedWallet!.id) {
        setState(() => _error = 'Select a different target wallet');
        return;
      }
      await txRepo.addTransfer(
        fromWalletId: _selectedWallet!.id,
        toWalletId: _selectedToWallet!.id,
        amountMinor: amountMinor,
        date: now,
        currencyCode: currency,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      );
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Transaction'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'expense', label: Text('Expense')),
                ButtonSegment(value: 'income', label: Text('Income')),
                ButtonSegment(value: 'transfer', label: Text('Transfer')),
              ],
              selected: {_type},
              onSelectionChanged: (val) => setState(() => _type = val.first),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Wallet>(
              initialValue: _selectedWallet,
              decoration: InputDecoration(labelText: _type == 'transfer' ? 'From Wallet' : 'Wallet'),
              items: _wallets.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
              onChanged: (w) => setState(() => _selectedWallet = w),
            ),
            if (_type == 'transfer') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Wallet>(
                initialValue: _selectedToWallet,
                decoration: const InputDecoration(labelText: 'To Wallet'),
                items: _wallets.map((w) => DropdownMenuItem(value: w, child: Text(w.name))).toList(),
                onChanged: (w) => setState(() => _selectedToWallet = w),
              ),
            ] else ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Category>(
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
              decoration: const InputDecoration(labelText: 'Amount'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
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
