import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/models/transaction.dart';
import 'package:wallet_app/domain/models/wallet.dart';
import 'package:wallet_app/features/transactions/add_transaction_dialog.dart';
import 'package:wallet_app/ui/reload_on_change.dart';

class TransactionHistoryScreen extends StatefulWidget {
  final AppDatabase database;
  const TransactionHistoryScreen({super.key, required this.database});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> with ReloadOnChange {
  late final TransactionRepository _txRepo;
  late final WalletRepository _walletRepo;
  late final CategoryRepository _catRepo;
  List<Transaction> _transactions = [];
  Map<int, Wallet> _wallets = {};
  Map<int, Category> _categories = {};

  @override
  void initState() {
    super.initState();
    _txRepo = TransactionRepository(widget.database);
    _walletRepo = WalletRepository(widget.database);
    _catRepo = CategoryRepository(widget.database);
    reload();
  }

  @override
  AppDatabase get watchedDatabase => widget.database;

  @override
  Future<void> reload() async {
    final txs = await _txRepo.getAll(limit: -1);
    final wallets = await _walletRepo.getAll();
    final cats = await _catRepo.getAll();
    if (!mounted) return;
    setState(() {
      _transactions = txs;
      _wallets = {for (final w in wallets) w.id: w};
      _categories = {for (final c in cats) c.id: c};
    });
  }

  Future<void> _addTransaction() => showDialog<bool>(
        context: context,
        builder: (ctx) => AddTransactionDialog(database: widget.database),
      );

  Future<void> _deleteTransaction(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text('Are you sure you want to delete this transaction?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.expenseRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _txRepo.delete(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _transactions.length,
        itemBuilder: (context, index) {
          final tx = _transactions[index];
          final wallet = _wallets[tx.walletId];
          final category = tx.categoryId != null ? _categories[tx.categoryId!] : null;
          final isIncome = tx.type == 'income' || tx.type == 'transfer_in';

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: category != null
                    ? Color(int.parse(category.colorHex, radix: 16))
                    : Colors.grey,
                child: Icon(
                  tx.type.contains('transfer') ? Icons.swap_horiz : Icons.receipt,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              title: Text(category?.name ?? tx.type.toUpperCase()),
              subtitle: Text('${wallet?.name ?? 'Wallet'} • ${tx.date.toLocal().toString().split('.').first}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${isIncome ? '+' : '-'}${MoneyFormatter.format(tx.amountMinor, tx.currencyCode)}',
                    style: TextStyle(
                      color: isIncome ? AppTheme.incomeGreen : AppTheme.expenseRed,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _deleteTransaction(tx.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null, // tabs stay alive together, so the default tag would clash
        onPressed: _addTransaction,
        child: const Icon(Icons.add),
      ),
    );
  }
}

