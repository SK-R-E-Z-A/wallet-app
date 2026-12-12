# Wallet App (Flutter)

A universal offline personal finance wallet application built with Flutter, supporting **Android**, **iOS**, **Windows**, **macOS**, **Linux**, and **Web**.

## Features

- **Universal Responsive UI**: Automatically adapts between a wide NavigationRail (Desktop/Tablet) and a BottomNavigationBar (Mobile).
- **Multi-Currency & Conversion**: Track multiple wallets with different currencies and automatic conversion to your base currency.
- **Custom Branding**: Programmatic vector app logo using Flutter CustomPainter.
- **Robust Local Storage**: SQLite-backed offline storage (`sqflite` on mobile/web, `sqflite_common_ffi` on desktop).

## Getting Started

1. Ensure [Flutter](https://flutter.dev/) is installed.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run the application:
   ```bash
   flutter run
   ```

## License

MIT
