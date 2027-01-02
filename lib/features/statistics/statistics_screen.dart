import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/currency/currency_converter.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/domain/models/transaction.dart';
import 'package:wallet_app/ui/reload_on_change.dart';

class StatisticsScreen extends StatefulWidget {
  final AppDatabase database;
  const StatisticsScreen({super.key, required this.database});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> with ReloadOnChange {
  late final TransactionRepository _txRepo;
  late final SettingsRepository _settingsRepo;
  List<Transaction> _transactions = [];
  String _baseCurrency = 'USD';
  CurrencyConverter _converter = const CurrencyConverter({});

  @override
  AppDatabase get watchedDatabase => widget.database;

  @override
  void initState() {
    super.initState();
    _txRepo = TransactionRepository(widget.database);
    _settingsRepo = SettingsRepository(widget.database);
    reload();
  }

  @override
  Future<void> reload() async {
    final settings = await _settingsRepo.get();
    final converter = await RateRepository(widget.database).getConverter();
    final txs = await _txRepo.getAll(limit: -1);
    if (!mounted) return;
    setState(() {
      _baseCurrency = settings.baseCurrency;
      _converter = converter;
      _transactions = txs;
    });
  }

  @override
  Widget build(BuildContext context) {
    int totalIncome = 0;
    int totalExpense = 0;
    final missingRates = <String>{};
    for (final tx in _transactions) {
      final converted = _converter.convert(tx.amountMinor, tx.currencyCode, _baseCurrency);
      if (converted == null) {
        missingRates.add(tx.currencyCode);
      } else if (tx.type == 'income') {
        totalIncome += converted;
      } else if (tx.type == 'expense') {
        totalExpense += converted;
      }
    }
    final net = totalIncome - totalExpense;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Summary ($_baseCurrency)',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Divider(),
                  Text('Income: ${MoneyFormatter.format(totalIncome, _baseCurrency)}'),
                  const SizedBox(height: 8),
                  Text('Expense: ${MoneyFormatter.format(totalExpense, _baseCurrency)}'),
                  const SizedBox(height: 8),
                  Text('Net: ${MoneyFormatter.format(net, _baseCurrency)}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Recent Activity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Last ${_transactions.length} transactions · converted to $_baseCurrency'),
          if (missingRates.isNotEmpty)
            Text('Not counted, no exchange rate: ${missingRates.join(', ')}'),
        ],
      ),
    );
  }
}
