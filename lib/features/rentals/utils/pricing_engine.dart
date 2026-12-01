/// Pure pricing rules (no Flutter/Hive imports) so they are unit-testable.
class RentalPricing {
  const RentalPricing({
    required this.subtotal,
    required this.discountAmount,
    required this.depositFee,
    required this.total,
    required this.discountRate,
  });

  /// `pricePerDay × durationDays`
  final double subtotal;

  /// `subtotal × discountRate`
  final double discountAmount;

  /// Refundable deposit, never discounted.
  final double depositFee;

  /// `subtotal - discountAmount + depositFee`
  final double total;

  /// `0.0` or `0.10`
  final double discountRate;

  bool get hasDiscount => discountAmount > 0;
}

/// Bundle "hemat" discount engine.
///
/// Rule (business spec): **10% off** when the rental spans **2+ gear
/// categories** *or* lasts **at least 3 days**. The discount is applied to the
/// rental subtotal only — the deposit is always paid in full.
class PricingEngine {
  const PricingEngine._();

  static const double bundleDiscountRate = 0.10;
  static const int bundleMinDays = 3;
  static const int bundleMinCategories = 2;

  static RentalPricing compute({
    required double pricePerDay,
    required int durationDays,
    required double depositFee,
    int distinctCategories = 1,
  }) {
    final int days = durationDays < 1 ? 1 : durationDays;
    final double subtotal = _round(pricePerDay * days);
    // TODO(multi-item): orders currently hold a single gear, so
    // `distinctCategories` is always 1. The parameter is kept so the
    // "2+ kategori" rule works once multi-item carts land.
    final bool qualifies =
        days >= bundleMinDays || distinctCategories >= bundleMinCategories;
    final double rate = qualifies ? bundleDiscountRate : 0.0;
    final double discount = _round(subtotal * rate);

    return RentalPricing(
      subtotal: subtotal,
      discountAmount: discount,
      depositFee: depositFee,
      total: _round(subtotal - discount + depositFee),
      discountRate: rate,
    );
  }

  static double _round(double value) => (value * 100).roundToDouble() / 100;
}
