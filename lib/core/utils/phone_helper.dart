/// Indonesian phone number normalisation for WhatsApp deep links.
class PhoneHelper {
  const PhoneHelper._();

  /// Normalises `0812…`, `812…`, `+62 812…` or `62-812…` to `62812…`.
  /// Returns `null` when the input cannot be a valid mobile number.
  static String? normalize(String raw) {
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;

    final String normalized;
    if (digits.startsWith('62')) {
      normalized = digits;
    } else if (digits.startsWith('0')) {
      normalized = '62${digits.substring(1)}';
    } else if (digits.startsWith('8')) {
      normalized = '62$digits';
    } else {
      return null;
    }

    if (normalized.length < 10 || normalized.length > 15) return null;
    return normalized;
  }

  /// `6281234567890` -> `0812-3456-7890` for display (best effort).
  static String toDisplay(String raw) {
    final String? normalized = normalize(raw);
    if (normalized == null) return raw;
    final String local = '0${normalized.substring(2)}';
    if (local.length < 10) return local;
    return '${local.substring(0, 4)}-${local.substring(4, 8)}-${local.substring(8)}';
  }
}
