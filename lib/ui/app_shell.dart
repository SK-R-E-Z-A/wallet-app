import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/features/assistant/api_key_store.dart';
import 'package:wallet_app/features/assistant/assistant_screen.dart';
import 'package:wallet_app/features/dashboard/dashboard_screen.dart';
import 'package:wallet_app/features/settings/settings_screen.dart';
import 'package:wallet_app/features/transactions/transaction_history_screen.dart';
import 'package:wallet_app/features/statistics/statistics_screen.dart';
import 'package:wallet_app/features/wallets/wallets_screen.dart';
import 'package:wallet_app/ui/app_logo.dart';

class AppShell extends StatefulWidget {
  final AppDatabase database;
  final ApiKeyStore keyStore;
  const AppShell({super.key, required this.database, required this.keyStore});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 700;

    final screens = [
      DashboardScreen(database: widget.database),
      TransactionHistoryScreen(database: widget.database),
      AssistantScreen(database: widget.database, keyStore: widget.keyStore),
      WalletsScreen(database: widget.database),
      StatisticsScreen(database: widget.database),
      SettingsScreen(database: widget.database, keyStore: widget.keyStore),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) => setState(() => _currentIndex = index),
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: AppLogo(size: 40),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: Text('Transactions'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.auto_awesome_outlined),
                  selectedIcon: Icon(Icons.auto_awesome),
                  label: Text('Assistant'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  selectedIcon: Icon(Icons.account_balance_wallet),
                  label: Text('Wallets'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: Text('Stats'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: Text('Settings'),
                ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: screens,
              ),
            ),
          ],
        ),
      );
    } else {
      return Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'History'),
            BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: 'Assistant'),
            BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Wallets'),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
            BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
          ],
        ),
      );
    }
  }
}
