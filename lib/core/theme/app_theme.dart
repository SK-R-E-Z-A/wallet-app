import 'package:material_ui/material_ui.dart';

/// Global notifier so any screen can trigger an immediate theme rebuild
/// without passing a callback through the whole widget tree.
class ThemeNotifier extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  static ThemeNotifier instance = ThemeNotifier();

  void setMode(String m) {
    switch (m) {
      case 'light':
        _mode = ThemeMode.light;
        break;
      case 'dark':
        _mode = ThemeMode.dark;
        break;
      default:
        _mode = ThemeMode.system;
    }
    notifyListeners();
  }
}

class AppTheme {
  static const Color brand = Color(0xFF1F6FEB);
  static const Color surfaceDark = Color(0xFF1A1A1A);
  static const Color surfaceLight = Color(0xFFF5F7FA);
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textLight = Color(0xFFF5F7FA);
  static const Color mutedDark = Color(0xFF8C8A92);
  static const Color mutedLight = Color(0xFF6E6B73);

  static const Color incomeGreen = Color(0xFF2E7D32);
  static const Color expenseRed = Color(0xFFC62828);
  static const Color transferBlue = Color(0xFF1F6FEB);

  static ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: brand,
      surface: surfaceLight,
      onSurface: textDark,
      error: expenseRed,
    ),
    scaffoldBackgroundColor: surfaceLight,
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: textDark),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textDark),
      bodyMedium: TextStyle(fontSize: 14, color: textDark),
      bodySmall: TextStyle(fontSize: 12, color: mutedLight),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  );

  static ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: brand,
      surface: surfaceDark,
      onSurface: textLight,
      error: expenseRed,
    ),
    scaffoldBackgroundColor: surfaceDark,
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: textLight),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textLight),
      bodyMedium: TextStyle(fontSize: 14, color: textLight),
      bodySmall: TextStyle(fontSize: 12, color: mutedDark),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Color(0xFF1E1E22),
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  );
  AppTheme._();
}
