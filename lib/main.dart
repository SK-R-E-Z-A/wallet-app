import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/features/backup/backup_screen.dart';
import 'package:wallet_app/features/categories/categories_screen.dart';
import 'package:wallet_app/features/settings/settings_screen.dart';
import 'package:wallet_app/ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Conditional FFI init for desktop only
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  final database = await AppDatabase.open();
  final settings = await SettingsRepository(database).get();
  ThemeNotifier.instance.setMode(settings.themeMode);
  runApp(WalletApp(database: database));
}

class WalletApp extends StatefulWidget {
  final AppDatabase database;
  const WalletApp({super.key, required this.database});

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
          '/': (_) => AppShell(database: widget.database),
          '/categories': (_) => CategoriesScreen(database: widget.database),
          '/settings': (_) => SettingsScreen(database: widget.database),
          '/backup': (_) => BackupScreen(database: widget.database),
        },
      ),
    );
  }
}
