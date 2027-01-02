import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/features/assistant/api_key_store.dart';
import 'package:wallet_app/features/assistant/assistant_screen.dart';
import 'package:wallet_app/features/transactions/add_transaction_dialog.dart';
import 'package:wallet_app/main.dart';

import 'helpers.dart';

class FakeKeyStore extends ApiKeyStore {
  String? key;
  FakeKeyStore([this.key]);

  @override
  Future<String?> read() async => key;

  @override
  Future<void> write(String? value) async {
    key = value;
    notifyListeners();
  }
}

/// Lets real database work finish, then draws the result.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(initTestDatabaseFactory);

  late AppDatabase db;

  Future<void> setUpDatabase(WidgetTester tester) async {
    await tester.runAsync(() async {
      db = await openTestDatabase();
      await WalletRepository(db).create(name: 'Cash', openingBalanceMinor: 10000, currencyCode: 'MYR');
    });
  }

  http.Client draftingClient() {
    var round = 0;
    return MockClient((_) async {
      final steps = round++ == 0
          ? [
              {
                'type': 'function_call',
                'id': '1',
                'name': 'draft_transaction',
                'arguments': {'type': 'expense', 'amount': '12', 'category': 'Food & Drinks'},
              }
            ]
          : [
              {
                'type': 'model_output',
                'content': [
                  {'type': 'text', 'text': 'Check the card.'}
                ]
              }
            ];
      return http.Response(jsonEncode({'status': 'completed', 'steps': steps}), 200);
    });
  }

  Future<void> openDraft(WidgetTester tester) async {
    await setUpDatabase(tester);
    await tester.pumpWidget(MaterialApp(
        home: AssistantScreen(
            database: db, keyStore: FakeKeyStore('k'), httpClient: draftingClient())));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'lunch 12');
    await tester.tap(find.byTooltip('Send'));
    await settle(tester);
    expect(find.text('RM12.00'), findsOneWidget);
  }

  Future<int> savedCount(WidgetTester tester) async =>
      (await tester.runAsync(() => TransactionRepository(db).getAll()))!.length;

  testWidgets('confirming twice saves one transaction', (tester) async {
    await openDraft(tester);
    expect(await savedCount(tester), 0);
    await tester.tap(find.text('Confirm'));
    await tester.tap(find.text('Confirm'));
    await settle(tester);
    expect(find.text('Saved'), findsOneWidget);
    expect(await savedCount(tester), 1);
  });

  testWidgets('discarding saves nothing', (tester) async {
    await openDraft(tester);
    await tester.tap(find.text('Discard'));
    await settle(tester);
    expect(find.text('Discarded'), findsOneWidget);
    expect(await savedCount(tester), 0);
  });

  testWidgets('a deleted wallet shows an error instead of crashing', (tester) async {
    await openDraft(tester);
    await tester.runAsync(() => WalletRepository(db).delete(1));
    await tester.tap(find.text('Confirm'));
    await settle(tester);
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
  });

  testWidgets('a draft can be edited before saving', (tester) async {
    await openDraft(tester);
    await tester.tap(find.text('Edit'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, '12.00'), '15');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final saved = (await tester.runAsync(() => TransactionRepository(db).getAll()))!;
    expect(saved.single.amountMinor, 1500);
    expect(find.text('Saved with your changes'), findsOneWidget);
  });

  testWidgets('switching the form to income offers income categories', (tester) async {
    await setUpDatabase(tester);
    await tester.pumpWidget(MaterialApp(home: AddTransactionDialog(database: db)));
    await settle(tester);
    await tester.tap(find.text('Income'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Salary'), findsOneWidget);
  });

  testWidgets('the app has one menu, asks for a key, and refreshes totals', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await setUpDatabase(tester);
    final keys = FakeKeyStore();
    await tester.pumpWidget(WalletApp(database: db, keyStore: keys));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('RM100.00'), findsWidgets);

    await tester.runAsync(() => TransactionRepository(db).addExpense(
        walletId: 1, categoryId: 1, amountMinor: 1000, date: DateTime.now(), currencyCode: 'MYR'));
    await settle(tester);
    expect(find.text('RM90.00'), findsWidgets);

    await tester.tap(find.text('Assistant'));
    await settle(tester);
    expect(find.text('Add Gemini key'), findsOneWidget);
    await keys.write('k');
    await settle(tester);
    expect(find.text('Add Gemini key'), findsNothing);
    expect(find.byTooltip('Send'), findsOneWidget);
  });

  testWidgets('budgets, recurring, rates and backup open from Settings', (tester) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await setUpDatabase(tester);
    await tester.pumpWidget(WalletApp(database: db, keyStore: FakeKeyStore()));
    await settle(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    for (final (tile, content) in [
      ('Budgets', 'Add budget'),
      ('Recurring Payments', 'Add recurring item'),
      ('Exchange Rates', '1 USD = 4.18 MYR'),
      ('Backup & Restore', 'Export JSON Backup'),
    ]) {
      await tester.tap(find.text(tile));
      await settle(tester);
      expect(find.text(content), findsOneWidget, reason: tile);
      if (content.startsWith('Add')) {
        await tester.tap(find.text(content));
        await settle(tester);
        expect(find.text('Currency'), findsOneWidget, reason: tile);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cancel'));
        await settle(tester);
      }
      await tester.tap(find.byType(BackButton));
      await settle(tester);
    }
  });
}
