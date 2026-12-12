import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/currency/currency_converter.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/wallet.dart';
import 'package:wallet_app/features/transactions/add_transaction_dialog.dart';

class DashboardScreen extends StatefulWidget {
  final AppDatabase database;
  const DashboardScreen({super.key, required this.database});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final WalletRepository _walletRepo;
  late final SettingsRepository _settingsRepo;
  String _baseCurrency = 'USD';
  int _totalMinor = 0;
  List<_WalletCardData> _cards = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _walletRepo = WalletRepository(widget.database);
    _settingsRepo = SettingsRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final settings = await _settingsRepo.get();
    _baseCurrency = settings.baseCurrency;

    final wallets = await _walletRepo.getAll();
    final cards = <_WalletCardData>[];
    int total = 0;
    for (final w in wallets) {
      final bal = await _walletRepo.getBalance(w.id);
      final converted = convertCurrency(bal, w.currencyCode, _baseCurrency) ?? 0;
      total += converted;
      cards.add(_WalletCardData(
        wallet: w,
        balanceMinor: bal,
        convertedMinor: converted,
        baseCurrency: _baseCurrency,
      ));
    }
    if (!mounted) return;
    setState(() {
      _cards = cards;
      _totalMinor = total;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Summary board
                  _SummaryBoard(
                    totalMinor: _totalMinor,
                    baseCurrency: _baseCurrency,
                    walletCount: _cards.length,
                  ),
                  const SizedBox(height: 20),
                  Text('Wallets', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (_cards.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('No wallets yet. Add one under Wallets.')),
                    )
                  else
                    ..._cards.map((c) => _WalletCard(data: c)),
                ],
              ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              break;
            case 1:
              Navigator.pushNamed(context, '/transactions');
              break;
            case 2:
              Navigator.pushNamed(context, '/wallets');
              break;
            case 3:
              Navigator.pushNamed(context, '/statistics');
              break;
            case 4:
              Navigator.pushNamed(context, '/settings');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Transactions'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Wallets'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final added = await showDialog<bool>(
            context: context,
            builder: (_) => AddTransactionDialog(database: widget.database),
          );
          if (added == true && mounted) _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _SummaryBoard extends StatelessWidget {
  final int totalMinor;
  final String baseCurrency;
  final int walletCount;
  const _SummaryBoard({
    required this.totalMinor,
    required this.baseCurrency,
    required this.walletCount,
  });

  @override
  Widget build(BuildContext context) {
    final negative = totalMinor < 0;
    return Card(
      color: negative ? AppTheme.expenseRed.withValues(alpha: 0.08) : AppTheme.incomeGreen.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Total Balance', style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(
              MoneyFormatter.format(totalMinor, baseCurrency),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: negative ? AppTheme.expenseRed : AppTheme.incomeGreen,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Across $walletCount wallet${walletCount == 1 ? '' : 's'} · converted to $baseCurrency',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletCardData {
  final Wallet wallet;
  final int balanceMinor;
  final int convertedMinor;
  final String baseCurrency;
  _WalletCardData({
    required this.wallet,
    required this.balanceMinor,
    required this.convertedMinor,
    required this.baseCurrency,
  });
}

class _WalletCard extends StatelessWidget {
  final _WalletCardData data;
  const _WalletCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final negative = data.balanceMinor < 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(data.wallet.name),
        subtitle: Text(
          '${data.wallet.currencyCode} · ${MoneyFormatter.format(data.convertedMinor, data.baseCurrency)}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text(
          MoneyFormatter.format(data.balanceMinor, data.wallet.currencyCode),
          style: theme.textTheme.titleMedium?.copyWith(
            color: negative ? AppTheme.expenseRed : AppTheme.incomeGreen,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
