import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/theme/app_theme.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/domain/models/app_settings.dart';

class SettingsScreen extends StatefulWidget {
  final AppDatabase database;
  const SettingsScreen({super.key, required this.database});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsRepository _repo;
  AppSettings? _settings;

  @override
  void initState() {
    super.initState();
    _repo = SettingsRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final s = await _repo.get();
    if (!mounted) return;
    setState(() => _settings = s);
  }

  Future<void> _updateBaseCurrency(String currency) async {
    if (_settings == null) return;
    final updated = AppSettings(
      id: _settings!.id,
      themeMode: _settings!.themeMode,
      baseCurrency: currency,
      firstDayOfWeek: _settings!.firstDayOfWeek,
    );
    await _repo.update(updated);
    _load();
  }

  Future<void> _updateThemeMode(String mode) async {
    if (_settings == null) return;
    final updated = AppSettings(
      id: _settings!.id,
      themeMode: mode,
      baseCurrency: _settings!.baseCurrency,
      firstDayOfWeek: _settings!.firstDayOfWeek,
    );
    await _repo.update(updated);
    setState(() => _settings = updated);
    // Notify the app to rebuild with the new theme
    ThemeNotifier.instance.setMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Preferences', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(),
                ListTile(
                  title: const Text('Base Currency'),
                  subtitle: Text(_settings!.baseCurrency),
                  trailing: DropdownButton<String>(
                    value: _settings!.baseCurrency,
                    items: const [
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                      DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                      DropdownMenuItem(value: 'GBP', child: Text('GBP')),
                      DropdownMenuItem(value: 'JPY', child: Text('JPY')),
                    ],
                    onChanged: (val) {
                      if (val != null) _updateBaseCurrency(val);
                    },
                  ),
                ),
                ListTile(
                  title: const Text('Theme Mode'),
                  subtitle: Text(_settings!.themeMode),
                  trailing: DropdownButton<String>(
                    value: _settings!.themeMode,
                    items: const [
                      DropdownMenuItem(value: 'system', child: Text('System')),
                      DropdownMenuItem(value: 'light', child: Text('Light')),
                      DropdownMenuItem(value: 'dark', child: Text('Dark')),
                    ],
                    onChanged: (val) {
                      if (val != null) _updateThemeMode(val);
                    },
                  ),
                ),
                ListTile(
                  title: const Text('First Day of Week'),
                  subtitle: Text(_settings!.firstDayOfWeek == 1 ? 'Monday' : 'Sunday'),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Categories'),
                  leading: const Icon(Icons.category),
                  onTap: () => Navigator.pushNamed(context, '/categories'),
                ),
                ListTile(
                  title: const Text('Backup & Restore'),
                  leading: const Icon(Icons.backup),
                  onTap: () => Navigator.pushNamed(context, '/backup'),
                ),
              ],
            ),
    );
  }
}
