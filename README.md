# Wallet App

A personal finance app built with Flutter, with an optional AI assistant. Your data is kept in a local SQLite database, and everything except the assistant works offline.

## Features

- **AI assistant**: type "lunch 12 ringgit, cash" and confirm the card it fills in, or ask how much you spent
- **Insights** on the home screen: budgets running out, unusual spending and payments due soon. These work without AI
- **Wallets in several currencies**, converted to your base currency with rates you can edit
- **Transactions** with categories and a full history
- **Monthly budgets** per category
- **Recurring payments** on a schedule
- **Statistics** of where your money goes
- **Backup** of your data
- **Responsive layout**: a side rail on desktop and tablet, a bottom bar on phones

## AI assistant

1. Get a free key at [Google AI Studio](https://aistudio.google.com/apikey).
2. In the app, open **Settings > AI Assistant** and paste it.

The assistant uses Google Gemini. It never saves anything by itself: you confirm every entry. The app does all the maths and Gemini only words the answer.

**What goes to Google:** your messages, your wallet, category and budget names, and totals. Saved transactions and notes are not sent. On the free tier, Google may use what is sent to improve its products.

The key is kept in your system's encrypted storage and is left out of backups.

## Platforms

The repo includes the Windows runner. Flutter can add the others:

```bash
flutter create --platforms=android,ios,linux,macos,web .
```

## Run it

1. Install [Flutter](https://flutter.dev/).
2. On Windows, install Visual Studio with **Desktop development with C++** and the **C++ ATL** component, which the encrypted key storage needs.
3. Get the dependencies:
   ```bash
   flutter pub get
   ```
4. Run the app:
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
- `lib/domain/services/` adds up totals and finds insights
- `lib/features/` holds one folder per screen
- `test/` holds the tests

## License

Licensed under the [Apache License 2.0](LICENSE). Copyright 2026 Saiful Kabir Reza.
If you share this project or something built from it, keep the [NOTICE](NOTICE) file, which credits the author.
