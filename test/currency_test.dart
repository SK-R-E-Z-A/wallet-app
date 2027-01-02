import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_app/core/constants/app_constants.dart';
import 'package:wallet_app/core/currency/currency_converter.dart';
import 'package:wallet_app/data/repositories/rate_repository.dart';
import 'package:wallet_app/data/repositories/transaction_repository.dart';
import 'package:wallet_app/data/repositories/wallet_repository.dart';

import 'helpers.dart';

void main() {
  setUpAll(initTestDatabaseFactory);

  const converter = CurrencyConverter({
    'USD': 1000000,
    'MYR': 4180000,
    'EUR': 944730,
    'JPY': 162600000,
  });

  test('converts between currencies with the same decimals', () {
    expect(converter.convert(10000, 'USD', 'MYR'), 41800);
    expect(converter.convert(41800, 'MYR', 'USD'), 10000);
    expect(converter.convert(100, 'EUR', 'USD'), 106);
  });

  test('respects currencies without decimals', () {
    expect(converter.convert(10000, 'USD', 'JPY'), 16260);
    expect(converter.convert(16260, 'JPY', 'USD'), 10000);
  });

  test('handles negative and very large amounts', () {
    expect(converter.convert(-10000, 'USD', 'MYR'), -41800);
    expect(converter.convert(100000000000000, 'USD', 'MYR'), 418000000000000);
  });

  test('same currency is unchanged even without a rate', () {
    expect(converter.convert(123, 'XXX', 'XXX'), 123);
  });

  test('unknown currency returns null', () {
    expect(converter.convert(100, 'XXX', 'USD'), isNull);
  });

  test('parses and formats rates', () {
    expect(parseRateMicros('4.18'), 4180000);
    expect(parseRateMicros('162.6'), 162600000);
    expect(parseRateMicros('0'), isNull);
    expect(parseRateMicros('abc'), isNull);
    expect(formatRateMicros(4180000), '4.18');
    expect(formatRateMicros(1000000), '1');
  });

  test('a new database has a rate for every supported currency', () async {
    final db = await openTestDatabase();
    final rates = await RateRepository(db).getAll();
    expect(rates.keys.toSet(), kSupportedCurrencies.toSet());
    expect(rates['MYR'], 4180000);
  });

  test('an edited rate is used', () async {
    final db = await openTestDatabase();
    final repo = RateRepository(db);
    await repo.setRate('MYR', 5000000);
    expect((await repo.getConverter()).convert(100, 'USD', 'MYR'), 500);
  });

  test('a transfer between currencies credits the converted amount', () async {
    final db = await openTestDatabase();
    final wallets = WalletRepository(db);
    final usd = await wallets.create(name: 'U', openingBalanceMinor: 10000, currencyCode: 'USD');
    final jpy = await wallets.create(name: 'J', openingBalanceMinor: 0, currencyCode: 'JPY');
    await TransactionRepository(db).addTransfer(
      fromWalletId: usd,
      toWalletId: jpy,
      amountMinor: 10000,
      date: DateTime(2027),
      currencyCode: 'USD',
      toAmountMinor: 16260,
      toCurrencyCode: 'JPY',
    );
    expect(await wallets.getBalance(usd), 0);
    expect(await wallets.getBalance(jpy), 16260);
  });
}
