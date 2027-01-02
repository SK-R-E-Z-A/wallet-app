import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/features/assistant/assistant_service.dart';
import 'package:wallet_app/features/assistant/gemini_client.dart';

import 'helpers.dart';

Json call(String name, Json arguments, [String id = 'c1']) =>
    {'type': 'function_call', 'name': name, 'arguments': arguments, 'id': id};

Json say(String text) => {
      'type': 'model_output',
      'content': [
        {'type': 'text', 'text': text}
      ]
    };

void main() {
  setUpAll(initTestDatabaseFactory);

  late AppDatabase db;
  late AssistantService service;
  late List<http.Request> requests;

  /// Answers each request with the next item: steps, or an HTTP response.
  GeminiClient client(List<Object> answers) => GeminiClient(
        apiKey: 'secret-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          final answer = answers.removeAt(0);
          if (answer is Exception) throw answer;
          if (answer is http.Response) return answer;
          return http.Response.bytes(
              utf8.encode(jsonEncode({'status': 'completed', 'steps': answer})), 200);
        }),
      );

  Json body(int index) => jsonDecode(requests[index].body) as Json;
  List<Json> input(int index) => (body(index)['input'] as List).cast<Json>();
  String resultText(Json step) => ((step['result'] as List).single as Map)['text'] as String;

  setUp(() async {
    requests = [];
    db = await openTestDatabase();
    service = AssistantService(db, clock: () => DateTime(2027, 4, 15, 12));
    final wallets = WalletRepository(db);
    await wallets.create(name: 'Bank', openingBalanceMinor: 100000, currencyCode: 'USD', sortOrder: 1);
    await wallets.create(name: 'Cash', openingBalanceMinor: 50000, currencyCode: 'MYR', sortOrder: 2);
  });

  test('a spoken expense becomes a draft and nothing is saved', () async {
    final thought = {'type': 'thought', 'signature': 'abc'};
    final reply = await service.send(
      'lunch 12 ringgit, cash',
      client([
        [
          thought,
          call('draft_transaction', {
            'type': 'expense', 'amount': '12', 'currency': 'MYR', 'wallet': 'cash', //
            'category': 'Food & Drinks', 'note': 'Lunch',
          }),
        ],
        [say('Please check the card.')],
      ]),
    );
    final draft = reply.drafts.single;
    expect(reply.text, 'Please check the card.');
    expect((draft.amountMinor, draft.wallet.name, draft.category!.name, draft.note, draft.convertedFrom),
        (1200, 'Cash', 'Food & Drinks', 'Lunch', null));
    expect(await TransactionRepository(db).getAll(), isEmpty);

    // Request shape, as Google documents it.
    final request = requests.first;
    expect(request.url.toString(), 'https://generativelanguage.googleapis.com/v1beta/interactions');
    expect(request.headers['x-goog-api-key'], 'secret-key');
    expect(request.body, isNot(contains('secret-key')));
    expect(body(0)['store'], false);
    expect(body(0)['system_instruction'], contains('Thursday 2027-04-15'));
    expect(input(1).map((s) => s['type']), ['user_input', 'thought', 'function_call', 'function_result']);
    expect(input(1)[1], thought);
    expect(input(1)[3]['call_id'], 'c1');

    await draft.save(db);
    expect(await WalletRepository(db).getBalance(draft.wallet.id), 48800);
  });

  Future<AssistantReply> draftWith(Json arguments) => service.send(
      'x', client([[call('draft_transaction', arguments)], [say('ok')]]));

  test('without a wallet name, the one in the stated currency is used', () async {
    final reply = await draftWith({'type': 'expense', 'amount': 5, 'currency': 'myr', 'category': 'Groceries'});
    expect(reply.drafts.single.wallet.name, 'Cash');
    expect(reply.drafts.single.amountMinor, 500);
  });

  test('an amount in another currency is converted and labelled', () async {
    final reply = await draftWith(
        {'type': 'expense', 'amount': '41.80', 'currency': 'MYR', 'wallet': 'Bank', 'category': 'Groceries'});
    expect(reply.drafts.single.amountMinor, 1000);
    expect(reply.drafts.single.convertedFrom, 'RM41.80');
  });

  test('a transfer draft credits the converted amount', () async {
    final reply = await draftWith(
        {'type': 'transfer', 'amount': '10', 'wallet': 'Bank', 'to_wallet': 'Cash', 'date': '2027-04-14'});
    await reply.drafts.single.save(db);
    final rows = await TransactionRepository(db).getAll();
    expect({for (final t in rows) t.type: t.amountMinor}, {'transfer_out': 1000, 'transfer_in': 4180});
    expect(rows.first.date, DateTime(2027, 4, 14));
  });

  for (final (name, arguments) in <(String, Json)>[
    ('unknown category', {'type': 'expense', 'amount': '5', 'category': 'Yachts'}),
    ('income category on an expense', {'type': 'expense', 'amount': '5', 'category': 'Salary'}),
    ('zero amount', {'type': 'expense', 'amount': '0', 'category': 'Groceries'}),
    ('negative amount', {'type': 'expense', 'amount': '-5', 'category': 'Groceries'}),
    ('impossible date', {'type': 'expense', 'amount': '5', 'category': 'Groceries', 'date': '2027-02-31'}),
    ('unknown currency', {'type': 'expense', 'amount': '5', 'category': 'Groceries', 'currency': 'XXX'}),
    ('transfer to the same wallet', {'type': 'transfer', 'amount': '5', 'wallet': 'Cash', 'to_wallet': 'Cash'}),
    ('unknown type', {'type': 'loan', 'amount': '5'}),
  ]) {
    test('$name is sent back to the model as an error', () async {
      final reply = await draftWith(arguments);
      expect(reply.drafts, isEmpty);
      expect(input(1).last['is_error'], true);
    });
  }

  test('spending answers use app totals and never send transactions or notes', () async {
    final cash = (await WalletRepository(db).getAll()).last;
    final food = (await CategoryRepository(db).getAll()).firstWhere((c) => c.name == 'Groceries');
    for (final amount in [1234, 1111]) {
      await TransactionRepository(db).addExpense(
          walletId: cash.id, categoryId: food.id, amountMinor: amount,
          date: DateTime(2027, 4, 30, 23), currencyCode: 'MYR', note: 'private note');
    }
    await service.send('food?', client([
      [
        call('get_spending', {'from': '2027-04-01', 'to': '2027-04-30', 'wallet': 'Cash'}, 'a'),
        call('get_balances', {}, 'b'),
        call('get_budgets', {}, 'c'),
      ],
      [say('done')],
    ]));
    final results = input(1).where((s) => s['type'] == 'function_result').toList();
    expect(results.map((r) => r['call_id']), ['a', 'b', 'c']);
    expect(jsonDecode(resultText(results[0]))['spending_by_category'], {'Groceries': r'$5.61'});
    for (final request in requests) {
      expect(request.body, isNot(contains('private note')));
      expect(request.body, isNot(contains('12.34')));
    }
  });

  test('a failed request leaves the conversation unchanged', () async {
    await service.send('first', client([[say('one')]]));
    service.noteEvent('the user confirmed a card');
    await expectLater(service.send('second', client([http.Response('{}', 503)])),
        throwsA(isA<GeminiException>()));
    await service.send('again', client([[say('two')]]));
    final sent = input(requests.length - 1);
    expect(sent.map((s) => s['type']), ['user_input', 'model_output', 'user_input']);
    expect(jsonEncode(sent.last), contains('the user confirmed a card'));
    expect(jsonEncode(sent), isNot(contains('second')));
  });

  test('a draft survives when the follow-up request fails', () async {
    final reply = await service.send('x', client([
      [call('draft_transaction', {'type': 'expense', 'amount': '5', 'category': 'Groceries'})],
      http.Response('', 500),
    ]));
    expect(reply.drafts, hasLength(1));
  });

  test('a model that never stops calling tools is cut off', () async {
    final answers = [for (var i = 0; i < 20; i++) [call('get_balances', {})]];
    await expectLater(service.send('x', client(answers)), throwsA(isA<GeminiException>()));
    expect(requests.length, lessThan(10));
  });

  for (final (answer, expected) in <(Object, String)>[
    (http.Response('{"error":{"message":"API key not valid."}}', 400), 'API key'),
    (http.Response('{}', 403), 'API key'),
    (http.Response('{}', 429), 'limit'),
    (http.Response('<html>', 502), 'having problems'),
    (http.Response('not json', 200), 'could not read'),
    (http.ClientException('offline'), 'internet'),
    (<Json>[], 'did not answer'),
  ]) {
    test('error message mentions "$expected" for $answer', () async {
      await expectLater(
        service.send('x', client([answer])),
        throwsA(isA<GeminiException>().having((e) => e.message, 'message', contains(expected))),
      );
    });
  }
}
