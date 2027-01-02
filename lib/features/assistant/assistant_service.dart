import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/settings_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';
import 'package:wallet_app/domain/models/transaction_draft.dart';
import 'package:wallet_app/features/assistant/assistant_tools.dart';
import 'package:wallet_app/features/assistant/gemini_client.dart';

class AssistantReply {
  final String text;
  final List<TransactionDraft> drafts;
  const AssistantReply(this.text, this.drafts);
}

/// Runs the conversation: sends messages, runs the tools Gemini asks for, and
/// collects drafts. It never saves anything.
class AssistantService {
  static const _maxRounds = 6;
  static const _maxTurns = 10;

  final AppDatabase database;
  final DateTime Function() clock;

  /// Finished turns, oldest first. Kept in memory only.
  final List<List<Json>> _turns = [];
  final List<String> _events = [];

  AssistantService(this.database, {this.clock = DateTime.now});

  /// Tells Gemini, with the next message, what the user did with a card.
  void noteEvent(String event) => _events.add(event);

  /// Throws [GeminiException] on failure, leaving the conversation as it was.
  Future<AssistantReply> send(String message, GeminiClient client) async {
    final now = clock();
    final tools = AssistantTools(
      database: database,
      wallets: await WalletRepository(database).getAll(),
      categories: await CategoryRepository(database).getAll(),
      converter: await RateRepository(database).getConverter(),
      now: now,
    );
    final instruction = await _instruction(tools);
    final events = List.of(_events);
    final turn = <Json>[
      {
        'type': 'user_input',
        'content': [
          {
            'type': 'text',
            'text': [for (final e in events) '[App: $e]', message].join('\n'),
          },
        ],
      },
    ];
    final drafts = <TransactionDraft>[];

    for (var round = 0; round < _maxRounds; round++) {
      final List<Json> steps;
      try {
        steps = await client.create(
          systemInstruction: instruction,
          input: [for (final past in _turns) ...past, ...turn],
          tools: AssistantTools.declarations,
        );
      } on GeminiException {
        // A card that was already made is still useful.
        if (drafts.isEmpty) rethrow;
        return AssistantReply('', drafts);
      }
      turn.addAll(steps);

      final calls = steps.where((s) => s['type'] == 'function_call').toList();
      if (calls.isEmpty) {
        final text = _textOf(steps);
        if (text.isEmpty && drafts.isEmpty) {
          throw const GeminiException('Gemini did not answer. Try asking in another way.');
        }
        _turns.add(turn);
        if (_turns.length > _maxTurns) _turns.removeAt(0);
        _events.removeRange(0, events.length);
        return AssistantReply(text, drafts);
      }
      for (final call in calls) {
        final name = '${call['name']}';
        final arguments = call['arguments'];
        final result = await tools.run(name, arguments is Map ? Json.from(arguments) : {});
        if (result.draft != null) drafts.add(result.draft!);
        turn.add({
          'type': 'function_result',
          'name': name,
          'call_id': call['id'],
          'result': [
            {'type': 'text', 'text': jsonEncode(result.data)},
          ],
          if (result.isError) 'is_error': true,
        });
      }
    }
    if (drafts.isNotEmpty) return AssistantReply('', drafts);
    throw const GeminiException('That took too many steps. Try a simpler question.');
  }

  Future<String> _instruction(AssistantTools tools) async {
    final base = (await SettingsRepository(database).get()).baseCurrency;
    String names(String type) =>
        tools.categories.where((c) => c.type == type).map((c) => c.name).join(', ');
    return '''
You are the assistant inside a personal money tracker. Today is ${DateFormat('EEEE yyyy-MM-dd', 'en_US').format(tools.now)}.
Main currency: $base.
Wallets: ${tools.wallets.isEmpty ? 'none yet' : tools.wallets.map((w) => '${w.name} (${w.currencyCode})').join(', ')}.
Expense categories: ${names('expense')}.
Income categories: ${names('income')}.

Rules:
- When the user reports spending, income or a transfer, call draft_transaction. Pick the best matching category yourself. Ask only if the amount is missing.
- A draft is not saved. Never say it is saved; ask the user to check and confirm the card.
- For any question about amounts, call a tool and use its numbers exactly. Never do your own sums or guess.
- You only see totals, not single transactions. You cannot edit or delete anything. Say so if asked, and point to the History tab.
- If a result lists currencies that were not counted, tell the user.
- You may give short, practical budgeting tips. Do not recommend specific investments.
- Reply in the user's language in one to three short sentences of plain text, without Markdown.''';
  }

  String _textOf(List<Json> steps) => [
        for (final step in steps)
          if (step['type'] == 'model_output' && step['content'] is List)
            for (final part in step['content'] as List)
              if (part is Map && part['type'] == 'text') '${part['text'] ?? ''}',
      ].join().trim();
}
