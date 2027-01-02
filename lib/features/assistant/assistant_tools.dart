import 'package:wallet_app/core/currency/currency_converter.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/models/transaction_draft.dart';
import 'package:wallet_app/domain/models/wallet.dart';
import 'package:wallet_app/domain/services/summary_service.dart';
import 'package:wallet_app/features/assistant/gemini_client.dart';

/// Thrown for arguments the model should correct or ask the user about.
class _ToolError implements Exception {
  final String message;
  const _ToolError(this.message);
}

class ToolResult {
  final Json data;
  final bool isError;
  final TransactionDraft? draft;
  const ToolResult(this.data, {this.isError = false, this.draft});
}

/// What the model can ask the app to do. Results hold totals only, never
/// single transactions or notes, and nothing here writes to the database.
class AssistantTools {
  final AppDatabase database;
  final List<Wallet> wallets;
  final List<Category> categories;
  final CurrencyConverter converter;
  final DateTime now;

  AssistantTools({
    required this.database,
    required this.wallets,
    required this.categories,
    required this.converter,
    required this.now,
  });

  static const List<Json> declarations = [
    {
      'type': 'function',
      'name': 'draft_transaction',
      'description': 'Shows the user a card for one new transaction. The user must confirm it '
          'before it is saved. Call once per transaction.',
      'parameters': {
        'type': 'object',
        'properties': {
          'type': {
            'type': 'string',
            'enum': ['expense', 'income', 'transfer'],
          },
          'amount': {'type': 'string', 'description': 'Positive decimal number, e.g. "12.50"'},
          'currency': {
            'type': 'string',
            'description': 'ISO code, only if the user named a currency, e.g. "MYR" for ringgit',
          },
          'wallet': {'type': 'string', 'description': 'Wallet name, only if the user named one'},
          'to_wallet': {'type': 'string', 'description': 'Receiving wallet name, transfers only'},
          'category': {
            'type': 'string',
            'description': 'Exact category name. Required for expense and income.',
          },
          'date': {'type': 'string', 'description': 'YYYY-MM-DD. Leave out for today.'},
          'note': {'type': 'string', 'description': 'A few words on what it was, e.g. "Lunch"'},
        },
        'required': ['type', 'amount'],
      },
    },
    {
      'type': 'function',
      'name': 'get_spending',
      'description': 'Income, spending and spending per category for a date range. '
          'Transfers between wallets are not counted.',
      'parameters': {
        'type': 'object',
        'properties': {
          'from': {'type': 'string', 'description': 'First day, YYYY-MM-DD'},
          'to': {'type': 'string', 'description': 'Last day, included, YYYY-MM-DD'},
          'category': {'type': 'string', 'description': 'Exact category name, to count only that one'},
          'wallet': {'type': 'string', 'description': 'Wallet name, to count only that one'},
        },
        'required': ['from', 'to'],
      },
    },
    {
      'type': 'function',
      'name': 'get_balances',
      'description': 'Current balance of every wallet and the total.',
      'parameters': {'type': 'object', 'properties': <String, Object?>{}},
    },
    {
      'type': 'function',
      'name': 'get_budgets',
      'description': "This month's budgets and how much of each is spent.",
      'parameters': {'type': 'object', 'properties': <String, Object?>{}},
    },
  ];

  Future<ToolResult> run(String name, Json arguments) async {
    try {
      switch (name) {
        case 'draft_transaction':
          return ToolResult(
            const {'status': 'Card shown to the user. Not saved until they confirm it.'},
            draft: _draft(arguments),
          );
        case 'get_spending':
          return ToolResult(await _spending(arguments));
        case 'get_balances':
          return ToolResult(await _balances());
        case 'get_budgets':
          return ToolResult(await _budgets());
        default:
          throw _ToolError('There is no tool called $name.');
      }
    } on _ToolError catch (e) {
      return ToolResult({'error': e.message}, isError: true);
    }
  }

  TransactionDraft _draft(Json arguments) {
    final type = _text(arguments, 'type');
    if (type != 'expense' && type != 'income' && type != 'transfer') {
      throw const _ToolError('type must be expense, income or transfer.');
    }
    if (wallets.isEmpty) {
      throw const _ToolError('There are no wallets. Ask the user to add one in the Wallets tab first.');
    }

    final currency = _text(arguments, 'currency')?.toUpperCase();
    final walletName = _text(arguments, 'wallet');
    final toWallet = type == 'transfer' ? _wallet(_required(arguments, 'to_wallet')) : null;
    final Wallet wallet;
    if (walletName != null) {
      wallet = _wallet(walletName);
    } else {
      // The card shows the choice and the user can change it.
      final options = wallets.where((w) => w.id != toWallet?.id);
      wallet = options.where((w) => w.currencyCode == currency).firstOrNull ??
          options.firstOrNull ??
          (throw const _ToolError('A transfer needs two different wallets.'));
    }
    if (wallet.id == toWallet?.id) {
      throw const _ToolError('A transfer needs two different wallets.');
    }

    final statedCurrency = currency ?? wallet.currencyCode;
    final stated = MoneyFormatter.parseMinor(_required(arguments, 'amount'), statedCurrency);
    if (stated == null || stated <= 0) {
      throw const _ToolError('amount must be a number above zero.');
    }
    final amount = converter.convert(stated, statedCurrency, wallet.currencyCode);
    if (amount == null) throw _ToolError('There is no exchange rate for $statedCurrency.');
    if (amount == 0) throw const _ToolError('The amount is too small for that wallet.');

    final day = _optionalDate(arguments, 'date');
    return TransactionDraft(
      type: type!,
      wallet: wallet,
      toWallet: toWallet,
      category: type == 'transfer' ? null : _category(_required(arguments, 'category'), type: type),
      amountMinor: amount,
      date: day == null || day == DateTime(now.year, now.month, now.day) ? now : day,
      note: _text(arguments, 'note'),
      convertedFrom: statedCurrency == wallet.currencyCode
          ? null
          : MoneyFormatter.format(stated, statedCurrency),
    );
  }

  Future<Json> _spending(Json arguments) async {
    final from = _date(arguments, 'from');
    final to = _date(arguments, 'to');
    if (to.isBefore(from)) throw const _ToolError('to must not be before from.');
    final category = _text(arguments, 'category');
    final wallet = _text(arguments, 'wallet');
    final summary = await SummaryService(database).spending(
      from: from,
      until: DateTime(to.year, to.month, to.day + 1),
      categoryId: category == null ? null : _category(category).id,
      walletId: wallet == null ? null : _wallet(wallet).id,
    );
    String money(int minor) => MoneyFormatter.format(minor, summary.currency);
    return {
      'income': money(summary.incomeMinor),
      'spending': money(summary.expenseMinor),
      'income_minus_spending': money(summary.incomeMinor - summary.expenseMinor),
      'spending_by_category': {
        for (final c in summary.expensesByCategory) c.name: money(c.amountMinor),
      },
      ..._missing(summary.missingRates),
    };
  }

  Future<Json> _balances() async {
    final summary = await SummaryService(database).balances();
    return {
      'total': MoneyFormatter.format(summary.totalMinor, summary.currency),
      'wallets': [
        for (final w in summary.wallets)
          {'name': w.wallet.name, 'balance': MoneyFormatter.format(w.balanceMinor, w.wallet.currencyCode)},
      ],
      ..._missing(summary.missingRates),
    };
  }

  Future<Json> _budgets() async {
    final statuses = await SummaryService(database).budgetStatuses(now);
    return {
      'budgets': [
        for (final s in statuses)
          {
            'name': s.budget.name,
            'category': s.categoryName ?? 'All spending',
            'limit': MoneyFormatter.format(s.budget.targetAmountMinor, s.budget.currencyCode),
            'spent': MoneyFormatter.format(s.spentMinor, s.budget.currencyCode),
            'left': MoneyFormatter.format(
                s.budget.targetAmountMinor - s.spentMinor, s.budget.currencyCode),
            'percent_used': s.percent,
            ..._missing(s.missingRates),
          },
      ],
    };
  }

  Json _missing(Set<String> currencies) => {
        if (currencies.isNotEmpty) 'not_counted_no_exchange_rate': currencies.toList(),
      };

  String? _text(Json arguments, String key) {
    final text = arguments[key]?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  String _required(Json arguments, String key) =>
      _text(arguments, key) ?? (throw _ToolError('$key is missing. Ask the user if it is unclear.'));

  DateTime _date(Json arguments, String key) => _parseDate(_required(arguments, key), key);

  DateTime? _optionalDate(Json arguments, String key) {
    final text = _text(arguments, key);
    return text == null ? null : _parseDate(text, key);
  }

  DateTime _parseDate(String text, String key) {
    final date = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ? DateTime.tryParse(text) : null;
    // DateTime turns 31 February into 3 March; reject that instead.
    if (date == null || !date.toIso8601String().startsWith(text)) {
      throw _ToolError('$key must be a real date as YYYY-MM-DD.');
    }
    return date;
  }

  Wallet _wallet(String name) => _match(wallets, (w) => w.name, name, 'wallet');

  Category _category(String name, {String? type}) => _match(
      categories.where((c) => type == null || c.type == type).toList(), (c) => c.name, name, 'category');

  T _match<T>(List<T> items, String Function(T) nameOf, String wanted, String kind) {
    final lower = wanted.toLowerCase();
    final exact = items.where((i) => nameOf(i).toLowerCase() == lower);
    if (exact.isNotEmpty) return exact.first;
    final partial = items.where((i) => nameOf(i).toLowerCase().contains(lower));
    if (partial.length == 1) return partial.first;
    throw _ToolError('No single $kind matches "$wanted". Choose from: ${items.map(nameOf).join(', ')}.');
  }
}
