# Wallet App

An offline personal finance app built with Flutter. Your money data stays on your device in a local SQLite database.

## Features

- **Wallets in several currencies**, with conversion to your base currency
- **Transactions** with categories and a full history
- **Budgets** per category
- **Recurring payments** on a schedule
- **Statistics** of where your money goes
- **Backup** of your data
- **Responsive layout**: a side rail on desktop and tablet, a bottom bar on phones

## Platforms

The repo includes the Windows runner. Flutter can add the others:

```bash
flutter create --platforms=android,ios,linux,macos,web .
```

## Run it

1. Install [Flutter](https://flutter.dev/).
2. Get the dependencies:
   ```bash
   flutter pub get
   ```
3. Run the app:
   ```bash
   flutter run -d windows
   ```

## Tests

```bash
flutter test
```

## Project structure

- `lib/data/` holds the database and repositories
- `lib/domain/models/` holds wallets, transactions, budgets and categories
- `lib/features/` holds one folder per screen
- `test/` holds the repository tests

## License

Licensed under the [Apache License 2.0](LICENSE). Copyright 2026 Saiful Kabir Reza.
If you share this project or something built from it, keep the [NOTICE](NOTICE) file, which credits the author.
