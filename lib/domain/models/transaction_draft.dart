import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/domain/models/category.dart';
import 'package:wallet_app/domain/models/wallet.dart';

class DraftException implements Exception {
  final String message;
  const DraftException(this.message);

  @override
  String toString() => message;
}

/// A transaction that has not been saved. Only [save] writes it.
class TransactionDraft {
  final String type; // 'expense' | 'income' | 'transfer'
  final Wallet wallet;
  final Wallet? toWallet; // transfers only
  final Category? category; // expense and income only
  final int amountMinor; // in the currency of [wallet]
  final DateTime date;
  final String? note;

  /// Set when the amount was given in another currency, e.g. "RM12.00".
  final String? convertedFrom;

  const TransactionDraft({
    required this.type,
    required this.wallet,
    required this.amountMinor,
    required this.date,
    this.toWallet,
    this.category,
    this.note,
    this.convertedFrom,
  });

  Future<void> save(AppDatabase database) async {
    final transactions = TransactionRepository(database);
    final currency = wallet.currencyCode;
    switch (type) {
      case 'expense':
        await transactions.addExpense(
          walletId: wallet.id,
          categoryId: category!.id,
          amountMinor: amountMinor,
          date: date,
          currencyCode: currency,
          note: note,
        );
      case 'income':
        await transactions.addIncome(
          walletId: wallet.id,
          categoryId: category!.id,
          amountMinor: amountMinor,
          date: date,
          currencyCode: currency,
          note: note,
        );
      case 'transfer':
        final target = toWallet!;
        final converter = await RateRepository(database).getConverter();
        final received = converter.convert(amountMinor, currency, target.currencyCode);
        if (received == null) {
          throw DraftException('No exchange rate from $currency to ${target.currencyCode}');
        }
        await transactions.addTransfer(
          fromWalletId: wallet.id,
          toWalletId: target.id,
          amountMinor: amountMinor,
          date: date,
          currencyCode: currency,
          toAmountMinor: received,
          toCurrencyCode: target.currencyCode,
          note: note,
        );
      default:
        throw DraftException('Unknown transaction type: $type');
    }
  }
}
