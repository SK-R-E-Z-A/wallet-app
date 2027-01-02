import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/database/database_location.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/features/assistant/api_key_store.dart';
import 'package:wallet_app/features/backup/backup_screen.dart';
import 'package:wallet_app/features/budgets/budgets_screen.dart';
import 'package:wallet_app/features/categories/categories_screen.dart';
import 'package:wallet_app/features/recurring/recurring_screen.dart';
import 'package:wallet_app/features/settings/exchange_rates_screen.dart';
import 'package:wallet_app/features/settings/settings_screen.dart';
import 'package:wallet_app/ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? databasePath; // null uses the default folder on phones
  // Conditional FFI init for desktop only
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    databasePath = await desktopDatabasePath();
  }
  final database = await AppDatabase.open(path: databasePath);
  final settings = await SettingsRepository(database).get();
  ThemeNotifier.instance.setMode(settings.themeMode);
  runApp(WalletApp(database: database, keyStore: SecureApiKeyStore()));
}

class WalletApp extends StatefulWidget {
  final AppDatabase database;
  final ApiKeyStore keyStore;
  const WalletApp({super.key, required this.database, required this.keyStore});

  @override
  State<WalletApp> createState() => _WalletAppState();
}

class _WalletAppState extends State<WalletApp> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeNotifier.instance,
      builder: (context, _) => MaterialApp(
        title: 'Wallet',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeNotifier.instance.mode,
        initialRoute: '/',
        routes: {
          '/': (_) => AppShell(database: widget.database, keyStore: widget.keyStore),
          '/categories': (_) => CategoriesScreen(database: widget.database),
          '/settings': (_) => SettingsScreen(database: widget.database, keyStore: widget.keyStore),
          '/budgets': (_) => BudgetsScreen(database: widget.database),
          '/recurring': (_) => RecurringScreen(database: widget.database),
          '/rates': (_) => ExchangeRatesScreen(database: widget.database),
          '/backup': (_) => BackupScreen(database: widget.database),
        },
      ),
    );
  }
}
