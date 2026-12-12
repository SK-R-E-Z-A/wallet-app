import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/budget_repository.dart';
import 'package:wallet_app/data/repositories/recurring_repository.dart';

class BackupScreen extends StatefulWidget {
  final AppDatabase database;
  const BackupScreen({super.key, required this.database});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  String _exportJson = '';
  final _importController = TextEditingController();
  String? _status;

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  Future<void> _exportData() async {
    final wallets = await WalletRepository(widget.database).getAll();
    final categories = await CategoryRepository(widget.database).getAll();
    final transactions = await TransactionRepository(widget.database).getAll(limit: 10000);
    final budgets = await BudgetRepository(widget.database).getAll();
    final recurring = await RecurringRepository(widget.database).getAll();

    final data = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'wallets': wallets.map((w) => w.toRow()).toList(),
      'categories': categories.map((c) => c.toRow()).toList(),
      'transactions': transactions.map((t) => t.toRow()).toList(),
      'budgets': budgets.map((b) => b.toRow()).toList(),
      'recurring': recurring.map((r) => r.toRow()).toList(),
    };

    setState(() {
      _exportJson = const JsonEncoder.withIndent('  ').convert(data);
      _status = 'Exported successfully';
    });
  }

  Future<void> _confirmRestore() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace current data?'),
        content: const Text(
          'Restoring deletes all wallets, transactions, categories, budgets '
          'and recurring items on this device, then imports the backup. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Replace')),
        ],
      ),
    );
    if (ok == true) _restoreData();
  }

  Future<void> _restoreData() async {
    try {
      final raw = _importController.text.trim();
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        throw const FormatException('Not a WalletApp v1 backup');
      }
      List<Map<String, Object?>> section(String key) =>
          (decoded[key] as List)
              .map((e) => Map<String, Object?>.from(e as Map))
              .toList();
      final db = widget.database.db;
      await db.transaction((txn) async {
        await txn.execute('DELETE FROM transactions');
        await txn.execute('DELETE FROM budgets');
        await txn.execute('DELETE FROM recurring_schedules');
        await txn.execute('DELETE FROM categories');
        await txn.execute('DELETE FROM wallets');
        for (final row in section('wallets')) {
          await txn.insert('wallets', row);
        }
        for (final row in section('categories')) {
          await txn.insert('categories', row);
        }
        for (final row in section('budgets')) {
          await txn.insert('budgets', row);
        }
        for (final row in section('recurring')) {
          await txn.insert('recurring_schedules', row);
        }
        for (final row in section('transactions')) {
          await txn.insert('transactions', row);
        }
      });
      if (mounted) setState(() => _status = 'Restore complete');
    } catch (e) {
      if (mounted) setState(() => _status = 'Restore failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Backup Data', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _exportData,
            icon: const Icon(Icons.download),
            label: const Text('Export JSON Backup'),
          ),
          const SizedBox(height: 12),
          if (_exportJson.isNotEmpty) ...[
            TextField(
              controller: TextEditingController(text: _exportJson),
              maxLines: 8,
              readOnly: true,
              decoration: const InputDecoration(labelText: 'Exported JSON'),
            ),
            const SizedBox(height: 24),
          ],
          Text('Restore Data', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _importController,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Paste Backup JSON here',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _importController.text.trim().isEmpty ? null : _confirmRestore,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Restore from JSON'),
          ),
          const SizedBox(height: 12),
          if (_status != null) Text(_status!, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
