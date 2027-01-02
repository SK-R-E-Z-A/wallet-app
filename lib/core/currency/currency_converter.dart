import 'package:wallet_app/core/constants/app_constants.dart';

/// Converts integer minor units between currencies.
///
/// [microsPerUsd] holds millionths of a currency unit per 1 USD, so 1 USD =
/// 4.18 MYR is stored as 4180000. All maths is done on integers.
class CurrencyConverter {
  final Map<String, int> microsPerUsd;

  const CurrencyConverter(this.microsPerUsd);

  /// Returns null when a rate is missing, so callers never show a made-up total.
  int? convert(int amountMinor, String from, String to) {
    if (from == to) return amountMinor;
    final fromRate = microsPerUsd[from];
    final toRate = microsPerUsd[to];
    if (fromRate == null || toRate == null || fromRate <= 0 || toRate <= 0) return null;

    final numerator =
        BigInt.from(amountMinor.abs()) * BigInt.from(toRate) * BigInt.from(pow10(currencyExponent(to)));
    final denominator = BigInt.from(fromRate) * BigInt.from(pow10(currencyExponent(from)));
    final rounded = (numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two);
    return amountMinor < 0 ? -rounded.toInt() : rounded.toInt();
  }
}

/// Parses a rate like "4.18" into micros. Returns null unless it is above zero.
int? parseRateMicros(String input) {
  final match = RegExp(r'^(\d{1,9})(?:\.(\d*))?$').firstMatch(input.trim());
  if (match == null) return null;
  final fraction = (match.group(2) ?? '').padRight(6, '0').substring(0, 6);
  final micros = int.parse(match.group(1)!) * 1000000 + int.parse(fraction);
  return micros > 0 ? micros : null;
}

String formatRateMicros(int micros) {
  final fraction = (micros % 1000000).toString().padLeft(6, '0').replaceFirst(RegExp(r'0+$'), '');
  final whole = micros ~/ 1000000;
  return fraction.isEmpty ? '$whole' : '$whole.$fraction';
}
