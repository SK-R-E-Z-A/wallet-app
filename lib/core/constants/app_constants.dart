const String kAppName = 'Wallet';
const int kDbVersion = 1;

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
