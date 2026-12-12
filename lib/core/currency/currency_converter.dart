/// FX rates against base currency (USD by default).
/// All rates are stored as minor units per major unit (e.g. 1 USD = 110 JPY → 110 in the map).
const Map<String, int> kFxRates = {
  'USD': 1,
  'EUR': 100, // 1 EUR = 1 USD in minor units
  'GBP': 100, // 1 GBP = 1 USD in minor units
  'JPY': 110, // 1 USD = 110 JPY
  'CAD': 100, // 1 USD = 100 CAD
  'AUD': 100, // 1 USD = 100 AUD
  'CHF': 100, // 1 USD = 100 CHF
  'INR': 83,  // 1 USD = 83 INR
  'CNY': 7,   // 1 USD = 7 CNY
  'BRL': 5,   // 1 USD = 5 BRL
  'MXN': 20,  // 1 USD = 20 MXN
};

/// Converts an amount from `sourceCurrency` to `targetCurrency` (minor units).
/// Returns `null` if either currency is not supported.
int? convertCurrency(int amountMinor, String sourceCurrency, String targetCurrency) {
  if (!kFxRates.containsKey(sourceCurrency) || !kFxRates.containsKey(targetCurrency)) {
    return null;
  }
  final baseMinor = kFxRates[sourceCurrency]! * amountMinor;
  return baseMinor ~/ kFxRates[targetCurrency]!;
}

/// Converts a list of per-currency amounts to base currency.
/// Useful for aggregating wallet balances or period totals.
Map<String, int> convertToBaseCurrency(Map<String, int> currencyAmounts, String baseCurrency) {
  final baseTotal = <String, int>{};
  for (final entry in currencyAmounts.entries) {
    final converted = convertCurrency(entry.value, entry.key, baseCurrency);
    if (converted != null) {
      baseTotal[baseCurrency] = (baseTotal[baseCurrency] ?? 0) + converted;
    }
  }
  return baseTotal;
}
