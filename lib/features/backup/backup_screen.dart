import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/backup_service.dart';
import 'package:wallet_app/data/database/app_database.dart';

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
    final json = await BackupService(widget.database).export();
    if (!mounted) return;
    setState(() {
      _exportJson = json;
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
      await BackupService(widget.database).restore(_importController.text.trim());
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
            onChanged: (_) => setState(() {}), // enables the button below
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
