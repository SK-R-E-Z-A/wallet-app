import 'package:wallet_app/core/constants/app_constants.dart';

/// Integer-only money formatting and parsing.
///
/// Amounts are always integer minor units (cents). We format by integer-dividing
/// and taking modulo — never by converting to double — so large balances stay
/// exact and never suffer float rounding drift.
class MoneyFormatter {
  MoneyFormatter._();

  /// Formats [minorUnits] for [currencyCode]. e.g. format(123456, 'USD') -> "$1,234.56"
  static String format(int minorUnits, String currencyCode, {bool withSymbol = true}) {
    final exp = currencyExponent(currencyCode);
    final scale = pow10(exp);
    final negative = minorUnits < 0;
    final abs = minorUnits.abs();
    final whole = abs ~/ scale;
    final frac = abs % scale;

    final grouped = _groupThousands(whole.toString());
    final fracPart = exp == 0 ? '' : '.${frac.toString().padLeft(exp, '0')}';

    final symbol = withSymbol ? (kCurrencySymbols[currencyCode.toUpperCase()] ?? currencyCode.toUpperCase()) : '';
    final sign = negative ? '-' : '';
    return symbol.isNotEmpty ? '$sign$symbol$grouped$fracPart' : '$sign$grouped$fracPart $currencyCode';
  }

  /// Formats without symbol or separators, for filling a text field: "1234.56".
  static String formatPlain(int minorUnits, String currencyCode) {
    final exp = currencyExponent(currencyCode);
    final scale = pow10(exp);
    final whole = '${minorUnits ~/ scale}';
    return exp == 0 ? whole : '$whole.${(minorUnits % scale).toString().padLeft(exp, '0')}';
  }

  /// Parses user input like "12.5" or "1,234.56" into integer minor units.
  /// Returns null when the input is not a valid non-negative decimal.
  static int? parseMinor(String input, String currencyCode) {
    final exp = currencyExponent(currencyCode);
    final cleaned = input.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d*))?$').firstMatch(cleaned);
    if (match == null) return null;
    final wholeStr = match.group(1)!;
    var fracStr = match.group(2) ?? '';
    // Truncate extra fraction digits beyond the currency exponent.
    if (fracStr.length > exp) fracStr = fracStr.substring(0, exp);
    fracStr = fracStr.padRight(exp, '0');
    final whole = int.tryParse(wholeStr);
    if (whole == null) return null;
    final frac = exp == 0 ? 0 : int.parse(fracStr);
    return whole * pow10(exp) + frac;
  }

  static String _groupThousands(String digits) {
    if (digits.length <= 3) return digits;
    final buf = StringBuffer();
    final first = digits.length % 3;
    if (first > 0) buf.write(digits.substring(0, first));
    for (var i = first; i < digits.length; i += 3) {
      if (buf.isNotEmpty) buf.write(',');
      buf.write(digits.substring(i, i + 3));
    }
    return buf.toString();
  }
}
