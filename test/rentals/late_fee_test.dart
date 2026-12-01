import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/features/rentals/utils/late_fee_calculator.dart';

void main() {
  group('LateFeeCalculator', () {
    test('returning on the due date is never late (time ignored)', () {
      final LateFeeResult fee = LateFeeCalculator.compute(
        endDate: DateTime(2026, 12, 1, 9),
        pricePerDay: 35000,
        depositFee: 50000,
        returnedAt: DateTime(2026, 12, 1, 21),
      );

      expect(fee.overdueDays, 0);
      expect(fee.lateFee, 0);
      expect(fee.isLate, isFalse);
      expect(fee.depositRefund, 50000);
      expect(fee.exceedsDeposit, isFalse);
    });

    test('two overdue days charge two days of rent', () {
      final LateFeeResult fee = LateFeeCalculator.compute(
        endDate: DateTime(2026, 12, 1),
        pricePerDay: 35000,
        depositFee: 50000,
        returnedAt: DateTime(2026, 12, 3, 15),
      );

      expect(fee.overdueDays, 2);
      expect(fee.lateFee, 70000);
      expect(fee.isLate, isTrue);
      // 50000 - 70000 would be negative -> floored at 0.
      expect(fee.depositRefund, 0);
      expect(fee.exceedsDeposit, isTrue);
    });

    test('fee is fully deducted while it stays below the deposit', () {
      final LateFeeResult fee = LateFeeCalculator.compute(
        endDate: DateTime(2026, 12, 1),
        pricePerDay: 15000,
        depositFee: 50000,
        returnedAt: DateTime(2026, 12, 2),
      );

      expect(fee.overdueDays, 1);
      expect(fee.lateFee, 15000);
      expect(fee.depositRefund, 35000);
      expect(fee.exceedsDeposit, isFalse);
    });

    test('early return has no fee and returns the whole deposit', () {
      final LateFeeResult fee = LateFeeCalculator.compute(
        endDate: DateTime(2026, 12, 10),
        pricePerDay: 20000,
        depositFee: 40000,
        returnedAt: DateTime(2026, 12, 5),
      );

      expect(fee.overdueDays, 0);
      expect(fee.lateFee, 0);
      expect(fee.depositRefund, 40000);
    });
  });
}
