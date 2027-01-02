import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/services/insight_service.dart';
import 'package:wallet_app/domain/services/summary_service.dart';
import 'package:wallet_app/features/transactions/add_transaction_dialog.dart';
import 'package:wallet_app/ui/reload_on_change.dart';

class DashboardScreen extends StatefulWidget {
  final AppDatabase database;
  const DashboardScreen({super.key, required this.database});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with ReloadOnChange {
  BalanceSummary? _balances;
  List<Insight> _insights = [];

  @override
  AppDatabase get watchedDatabase => widget.database;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  Future<void> reload() async {
    final balances = await SummaryService(widget.database).balances();
    final insights = await InsightService(widget.database).compute(DateTime.now());
    if (!mounted) return;
    setState(() {
      _balances = balances;
      _insights = insights;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balances = _balances;
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: reload,
        child: balances == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Summary board
                  _SummaryBoard(
                    totalMinor: balances.totalMinor,
                    baseCurrency: balances.currency,
                    walletCount: balances.wallets.length,
                    missingRates: balances.missingRates,
                  ),
                  const SizedBox(height: 20),
                  if (_insights.isNotEmpty) ...[
                    Text('Insights', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 12),
                    ..._insights.map((i) => _InsightCard(insight: i)),
                    const SizedBox(height: 12),
                  ],
                  Text('Wallets', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (balances.wallets.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('No wallets yet. Add one under Wallets.')),
                    )
                  else
                    ...balances.wallets.map((w) => _WalletCard(data: w, baseCurrency: balances.currency)),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null, // tabs stay alive together, so the default tag would clash
        onPressed: () => showDialog<bool>(
          context: context,
          builder: (_) => AddTransactionDialog(database: widget.database),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _SummaryBoard extends StatelessWidget {
  final int totalMinor;
  final String baseCurrency;
  final int walletCount;
  final Set<String> missingRates;
  const _SummaryBoard({
    required this.totalMinor,
    required this.baseCurrency,
    required this.walletCount,
    required this.missingRates,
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
            if (missingRates.isNotEmpty)
              Text(
                'Not counted, no exchange rate: ${missingRates.join(', ')}',
                style: const TextStyle(fontSize: 12, color: AppTheme.expenseRed),
              ),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final Insight insight;
  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (insight.level) {
      InsightLevel.alert => (Icons.error_outline, AppTheme.expenseRed),
      InsightLevel.warning => (Icons.trending_up, Colors.orange),
      InsightLevel.info => (Icons.event, AppTheme.brand),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(insight.title),
        subtitle: Text(insight.detail),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final WalletBalance data;
  final String baseCurrency;
  const _WalletCard({required this.data, required this.baseCurrency});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final negative = data.balanceMinor < 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(data.wallet.name),
        subtitle: Text(
          '${data.wallet.currencyCode} · ${data.convertedMinor == null ? 'no exchange rate' : MoneyFormatter.format(data.convertedMinor!, baseCurrency)}',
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
