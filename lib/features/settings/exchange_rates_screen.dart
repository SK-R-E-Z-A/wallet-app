import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/currency/currency_converter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';

class ExchangeRatesScreen extends StatefulWidget {
  final AppDatabase database;
  const ExchangeRatesScreen({super.key, required this.database});

  @override
  State<ExchangeRatesScreen> createState() => _ExchangeRatesScreenState();
}

class _ExchangeRatesScreenState extends State<ExchangeRatesScreen> {
  Map<String, int> _rates = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rates = await RateRepository(widget.database).getAll();
    if (mounted) setState(() => _rates = rates);
  }

  Future<void> _edit(String code, int current) async {
    var text = formatRateMicros(current);
    String? error;
    final micros = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('1 USD in $code'),
          content: TextFormField(
            initialValue: text,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Rate', errorText: error),
            onChanged: (v) => text = v,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final parsed = parseRateMicros(text);
                if (parsed == null) {
                  setDialogState(() => error = 'Enter a number above zero');
                } else {
                  Navigator.pop(ctx, parsed);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (micros == null) return;
    await RateRepository(widget.database).setRate(code, micros);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final codes = _rates.keys.where((c) => c != 'USD').toList()..sort();
    return Scaffold(
      appBar: AppBar(title: const Text('Exchange Rates')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Used to add up wallets in different currencies. The starting rates are from '
              '31 December 2026 and do not update by themselves. Tap one to change it.'),
          const SizedBox(height: 12),
          for (final code in codes)
            ListTile(
              title: Text(code),
              subtitle: Text('1 USD = ${formatRateMicros(_rates[code]!)} $code'),
              trailing: const Icon(Icons.edit),
              onTap: () => _edit(code, _rates[code]!),
            ),
        ],
      ),
    );
  }
}
