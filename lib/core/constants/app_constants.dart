const String kAppName = 'Wallet';
const int kDbVersion = 2;

/// Currencies the user can pick, with default rates in millionths of a unit per
/// 1 USD. Reference rates of 2026-12-31 (frankfurter.dev); editable in Settings.
const Map<String, int> kDefaultRateMicros = {
  'USD': 1000000,
  'MYR': 4180000,
  'EUR': 944730,
  'GBP': 786960,
  'JPY': 162600000,
  'CAD': 1443400,
  'AUD': 1542700,
  'CHF': 870000,
  'INR': 93530000,
  'CNY': 6666500,
  'BRL': 5717700,
  'MXN': 20030000,
};

final List<String> kSupportedCurrencies = List.unmodifiable(kDefaultRateMicros.keys);

/// Currencies where 1 major unit == 10^exponent minor units.
/// Default exponent (absent from map) is 2 (e.g. USD cents).
/// Zero-decimal currencies (JPY, KRW) map to 0. Three-decimal (KWD, BHD) map to 3.
const Map<String, int> kCurrencyExponents = {
  'JPY': 0,
  'KRW': 0,
  'VND': 0,
  'KWD': 3,
  'BHD': 3,
  'OMR': 3,
  'TND': 3,
};

int currencyExponent(String code) => kCurrencyExponents[code.toUpperCase()] ?? 2;

/// Common currency symbols used in formatting. Falls back to the code.
const Map<String, String> kCurrencySymbols = {
  'USD': r'$',
  'MYR': 'RM',
  'EUR': '€',
  'GBP': '£',
  'JPY': '¥',
  'CNY': '¥',
  'KRW': '₩',
  'INR': '₹',
  'IDR': 'Rp',
  'KWD': 'KD',
  'BHD': 'BD',
};

/// Integer 10^n without using floating-point exponentiation.
int pow10(int n) {
  var r = 1;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}
