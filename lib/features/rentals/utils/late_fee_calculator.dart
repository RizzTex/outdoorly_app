import '../../../core/utils/date_helpers.dart';

/// Result of the late-fee engine for one return.
class LateFeeResult {
  const LateFeeResult({
    required this.overdueDays,
    required this.lateFee,
    required this.depositFee,
    required this.depositRefund,
  });

  /// 0 when the gear came back on or before `endDate`.
  final int overdueDays;

  /// `overdueDays × pricePerDay`
  final double lateFee;

  final double depositFee;

  /// `depositFee - lateFee`, floored at 0.
  final double depositRefund;

  bool get isLate => overdueDays > 0;

  /// Late fee exceeds the deposit — the renter still owes money.
  bool get exceedsDeposit => lateFee > depositFee;
}

/// Late-fee calculator (`denda keterlambatan`).
///
/// All comparisons are date-only, mirroring [DateHelpers]: coming back on the
/// due date is never late, regardless of the hour.
class LateFeeCalculator {
  const LateFeeCalculator._();

  static LateFeeResult compute({
    required DateTime endDate,
    required double pricePerDay,
    required double depositFee,
    DateTime? returnedAt,
  }) {
    final DateTime returned = returnedAt ?? DateTime.now();
    final int rawDays = DateHelpers.daysBetween(endDate, returned);
    final int overdueDays = rawDays < 0 ? 0 : rawDays;
    final double lateFee = overdueDays * pricePerDay;

    return LateFeeResult(
      overdueDays: overdueDays,
      lateFee: lateFee,
      depositFee: depositFee,
      depositRefund: lateFee >= depositFee ? 0 : depositFee - lateFee,
    );
  }
}
