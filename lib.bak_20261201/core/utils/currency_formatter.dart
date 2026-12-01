/// Rupiah formatting helpers (id-ID style, no `intl` dependency).
class CurrencyFormatter {
  const CurrencyFormatter._();

  /// `35000` -> `Rp 35.000`
  static String formatRp(num value) => 'Rp ${_group(value)}';

  /// `35000` -> `Rp 35.000/hari`
  static String formatRpPerDay(num value) => '${formatRp(value)}/hari';

  /// Compact variant used by metric tiles.
  /// `1250000` -> `Rp 1,3 jt` · `35000` -> `Rp 35 rb`
  static String formatCompactRp(num value) {
    final double amount = value.abs().toDouble();
    final String sign = value < 0 ? '-' : '';
    if (amount >= 1000000) {
      final String formatted = (amount / 1000000).toStringAsFixed(1);
      return '${sign}Rp ${formatted.replaceAll('.', ',')} jt';
    }
    if (amount >= 1000) {
      return '${sign}Rp ${(amount / 1000).round()} rb';
    }
    return '${sign}Rp ${amount.round()}';
  }

  /// `1250000` -> `1.250.000` (digits only, thousands separators).
  static String _group(num value) {
    final String sign = value < 0 ? '-' : '';
    final String digits = value.abs().round().toString();
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return '$sign$buffer';
  }
}
