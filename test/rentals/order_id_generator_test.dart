import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/features/rentals/utils/order_id_generator.dart';

void main() {
  group('OrderIdGenerator', () {
    test('follows the OUT-YYYYMMDD-XXXX blueprint format', () {
      final String id = OrderIdGenerator.generate(
        now: DateTime(2026, 12, 1),
        random: Random(7),
      );

      expect(id, matches(RegExp(r'^OUT-20261201-[A-Z0-9]{4}$')));
      expect(OrderIdGenerator.isValid(id), isTrue);
      expect(id.startsWith('OUT-20261201-'), isTrue);
    });

    test('never repeats an existing id', () {
      final Random random = Random(42);
      final Set<String> existing = <String>{};

      for (int i = 0; i < 50; i++) {
        final String id = OrderIdGenerator.generate(
          now: DateTime(2026, 1, 5),
          random: random,
          existingIds: existing,
        );
        expect(existing.contains(id), isFalse, reason: 'duplicate $id');
        existing.add(id);
      }

      expect(existing.length, 50);
    });

    test('rejects malformed ids', () {
      expect(OrderIdGenerator.isValid('rent_101'), isFalse);
      expect(OrderIdGenerator.isValid('OUT-2026-ABCD'), isFalse);
      expect(OrderIdGenerator.isValid('OUT-20261201-abc'), isFalse);
      expect(OrderIdGenerator.isValid('OUT-20261201-ABC'), isFalse);
    });
  });
}
