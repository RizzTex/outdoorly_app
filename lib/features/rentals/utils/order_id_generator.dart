import 'dart:math';

/// Generates unique order IDs in the blueprint format:
/// `OUT-${YYYYMMDD}-${4 alphanumeric characters}` — e.g. `OUT-20261201-8X9A`.
class OrderIdGenerator {
  const OrderIdGenerator._();

  /// Ambiguous characters (0/O, 1/I) are left out so the ID stays readable
  /// when shown on a ticket.
  static const String alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static final RegExp _pattern = RegExp(r'^OUT-\d{8}-[A-Z0-9]{4}$');

  static bool isValid(String orderId) => _pattern.hasMatch(orderId);

  /// [now] and [random] are injectable so tests are deterministic.
  /// When [existingIds] already contains the candidate, a new suffix is drawn.
  static String generate({
    DateTime? now,
    Random? random,
    Set<String>? existingIds,
  }) {
    final DateTime date = now ?? DateTime.now();
    final Random source = random ?? Random();
    final String stamp = '${date.year.toString().padLeft(4, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';

    String candidate = _build(stamp, source);
    int guard = 0;
    while (existingIds != null &&
        existingIds.contains(candidate) &&
        guard < 64) {
      candidate = _build(stamp, source);
      guard++;
    }
    return candidate;
  }

  static String _build(String stamp, Random random) {
    final String suffix = List<String>.generate(
      4,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
    return 'OUT-$stamp-$suffix';
  }
}
