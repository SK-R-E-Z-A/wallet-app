import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/constants/app_constants.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/wallet.dart';
import 'package:wallet_app/ui/reload_on_change.dart';

class WalletsScreen extends StatefulWidget {
  final AppDatabase database;
  const WalletsScreen({super.key, required this.database});

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> with ReloadOnChange {
  late final WalletRepository _repo;
  List<Wallet> _wallets = [];
  Map<int, int> _balances = {};

  @override
  void initState() {
    super.initState();
    _repo = WalletRepository(widget.database);
    reload();
  }

  @override
  AppDatabase get watchedDatabase => widget.database;

  @override
  Future<void> reload() async {
    final wallets = await _repo.getAll();
    final balances = <int, int>{};
    for (final w in wallets) {
      balances[w.id] = await _repo.getBalance(w.id);
    }
    if (!mounted) return;
    setState(() {
      _wallets = wallets;
      _balances = balances;
    });
  }

  Future<void> _add() => showDialog<bool>(
        context: context,
        builder: (ctx) => _WalletDialog(database: widget.database),
      );

  Future<void> _delete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete wallet?'),
        content: const Text('Deleting a wallet also deletes its transactions.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await _repo.delete(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Wallets & Accounts')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Your Wallets', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Each wallet maintains its own balance and currency (e.g. USD, EUR, JPY). Use Categories separately for income and expense classification.',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ..._wallets.map((w) => _WalletTile(
            wallet: w,
            balanceMinor: _balances[w.id] ?? 0,
            onDelete: () => _delete(w.id),
          )),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Add Wallet'),
          ),
        ],
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  final Wallet wallet;
  final int balanceMinor;
  final VoidCallback onDelete;
  const _WalletTile({
    required this.wallet,
    required this.balanceMinor,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final negative = balanceMinor < 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(wallet.name),
        subtitle: Text(wallet.currencyCode),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              MoneyFormatter.format(balanceMinor, wallet.currencyCode),
              style: theme.textTheme.titleMedium?.copyWith(
                color: negative ? AppTheme.expenseRed : AppTheme.incomeGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete, size: 20),
              onPressed: onDelete,
              constraints: const BoxConstraints(),
              padding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletDialog extends StatefulWidget {
  final AppDatabase database;
  const _WalletDialog({required this.database});

  @override
  State<_WalletDialog> createState() => _WalletDialogState();
}

class _WalletDialogState extends State<_WalletDialog> {
  final _name = TextEditingController();
  String _currency = 'USD';
  final _opening = TextEditingController(text: '0');
  final _form = GlobalKey<FormState>();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final opening = MoneyFormatter.parseMinor(_opening.text, _currency);
    if (opening == null) {
      setState(() => _error = 'Invalid opening balance');
      return;
    }
    final repo = WalletRepository(widget.database);
    await repo.create(
      name: name,
      openingBalanceMinor: opening,
      currencyCode: _currency,
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New wallet'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Wallets hold your money (Bank accounts, Cash, Cards) in specific currencies.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Wallet Name (e.g. Chase Checking)'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: const InputDecoration(labelText: 'Currency'),
                items: kSupportedCurrencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _currency = val);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _opening,
                decoration: const InputDecoration(labelText: 'Opening Balance'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => MoneyFormatter.parseMinor(v ?? '', _currency) == null
                    ? 'Invalid amount'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _save,
          child: const Text('Save Wallet'),
        ),
      ],
    );
  }
}
