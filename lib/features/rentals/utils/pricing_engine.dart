/// Pure pricing rules (no Flutter/Hive imports) so they are unit-testable.
class RentalPricing {
  const RentalPricing({
    required this.subtotal,
    required this.discountAmount,
    required this.depositPerUnit,
    required this.depositTotal,
    required this.total,
    required this.discountRate,
    required this.quantity,
  });

  /// `pricePerDay × quantity × durationDays` (before the bundle discount).
  final double subtotal;

  /// `subtotal × discountRate`
  final double discountAmount;

  /// Refundable deposit for **one** unit, as configured in the catalog.
  final double depositPerUnit;

  /// `depositPerUnit × quantity` — the deposit is never discounted.
  final double depositTotal;

  /// `subtotal - discountAmount + depositTotal`
  final double total;

  /// `0.0` or `0.10`
  final double discountRate;

  /// Units rented in this order (always ≥ 1).
  final int quantity;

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
    int quantity = 1,
    int distinctCategories = 1,
  }) {
    final int days = durationDays < 1 ? 1 : durationDays;
    final int units = quantity < 1 ? 1 : quantity;
    final double depositPerUnit = depositFee < 0 ? 0 : depositFee;
    final double subtotal = _round(pricePerDay * units * days);
    // TODO(multi-item): orders currently hold a single gear, so
    // `distinctCategories` is always 1. The parameter is kept so the
    // "2+ kategori" rule works once multi-item carts land.
    final bool qualifies =
        days >= bundleMinDays || distinctCategories >= bundleMinCategories;
    final double rate = qualifies ? bundleDiscountRate : 0.0;
    final double discount = _round(subtotal * rate);
    final double depositTotal = _round(depositPerUnit * units);

    return RentalPricing(
      subtotal: subtotal,
      discountAmount: discount,
      depositPerUnit: depositPerUnit,
      depositTotal: depositTotal,
      total: _round(subtotal - discount + depositTotal),
      discountRate: rate,
      quantity: units,
    );
  }

  static double _round(double value) => (value * 100).roundToDouble() / 100;
}
