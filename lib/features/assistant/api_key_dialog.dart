import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/features/assistant/api_key_store.dart';

const String kAssistantPrivacyNote =
    'Your messages, wallet, category and budget names, and totals are sent to Google. '
    'Your saved transactions and notes are not. On the free tier, Google may use what is '
    'sent to improve its products.';

Future<void> showApiKeyDialog(BuildContext context, ApiKeyStore store) => showDialog<void>(
      context: context,
      builder: (_) => _ApiKeyDialog(store: store),
    );

class _ApiKeyDialog extends StatefulWidget {
  final ApiKeyStore store;
  const _ApiKeyDialog({required this.store});

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final _key = TextEditingController();
  bool _hasKey = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final key = await widget.store.read();
      if (mounted) setState(() => _hasKey = key != null);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not open secure storage on this device');
    }
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _write(String? key) async {
    try {
      await widget.store.write(key);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save to secure storage on this device');
    }
  }

  void _save() {
    final key = _key.text.trim();
    if (key.isEmpty || key.contains(RegExp(r'[^\x21-\x7E]'))) {
      setState(() => _error = 'Paste the key exactly as Google shows it');
    } else {
      _write(key);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Gemini API key'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SelectableText('Get a free key at aistudio.google.com/apikey and paste it here. '
                'It is stored encrypted on this device and left out of backups.'),
            const SizedBox(height: 12),
            TextField(
              controller: _key,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: _hasKey ? 'New key (one is already saved)' : 'API key',
                errorText: _error,
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            Text(kAssistantPrivacyNote, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        if (_hasKey) TextButton(onPressed: () => _write(null), child: const Text('Remove key')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
