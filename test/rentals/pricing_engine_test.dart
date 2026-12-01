import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/features/rentals/utils/pricing_engine.dart';

void main() {
  group('PricingEngine', () {
    test('2 days: no discount, deposit added on top', () {
      final RentalPricing pricing = PricingEngine.compute(
        pricePerDay: 35000,
        durationDays: 2,
        depositFee: 50000,
      );

      expect(pricing.subtotal, 70000);
      expect(pricing.discountAmount, 0);
      expect(pricing.hasDiscount, isFalse);
      expect(pricing.discountRate, 0);
      expect(pricing.total, 120000);
    });

    test('3 days: 10% off the rental subtotal only', () {
      final RentalPricing pricing = PricingEngine.compute(
        pricePerDay: 35000,
        durationDays: 3,
        depositFee: 50000,
      );

      expect(pricing.subtotal, 105000);
      expect(pricing.discountAmount, 10500);
      expect(pricing.discountRate, 0.10);
      // Deposit is never discounted.
      expect(pricing.total, 105000 - 10500 + 50000);
    });

    test('2 distinct categories also unlock the discount', () {
      final RentalPricing pricing = PricingEngine.compute(
        pricePerDay: 10000,
        durationDays: 1,
        depositFee: 20000,
        distinctCategories: 2,
      );

      expect(pricing.hasDiscount, isTrue);
      expect(pricing.discountAmount, 1000);
      expect(pricing.total, 29000);
    });

    test('duration below one day is billed as one day', () {
      final RentalPricing pricing = PricingEngine.compute(
        pricePerDay: 15000,
        durationDays: 0,
        depositFee: 25000,
      );

      expect(pricing.subtotal, 15000);
      expect(pricing.discountAmount, 0);
      expect(pricing.total, 40000);
    });

    test('rounds to two decimals', () {
      final RentalPricing pricing = PricingEngine.compute(
        pricePerDay: 12345,
        durationDays: 3,
        depositFee: 0,
      );

      expect(pricing.subtotal, 37035);
      expect(pricing.discountAmount, 3703.5);
      expect(pricing.total, 33331.5);
    });
  });
}
