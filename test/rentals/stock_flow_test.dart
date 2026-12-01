import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/features/gear_catalog/models/gear_model.dart';
import 'package:outdoorly_app/features/gear_catalog/providers/gear_provider.dart';
import 'package:outdoorly_app/features/reminders/providers/reminder_provider.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/providers/rental_provider.dart';
import 'package:outdoorly_app/features/rentals/utils/late_fee_calculator.dart';

void main() {
  group('Stock flow (QRIS pay -> stock -1 -> return -> stock +1)', () {
    test('confirmPayment decrements, return restores, availability follows', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final GearModel gear = gears.byId('gear_002')!; // stock 3
      final DateTime today = DateTime.now();

      // Drain the stock to exactly 1 left.
      for (int i = 0; i < gear.stock - 1; i++) {
        await rentals.createOrder(
          gear: gears.byId(gear.id)!,
          renterName: 'Penyewa $i',
          renterPhone: '08123456780$i',
          startDate: today,
          endDate: today.add(const Duration(days: 1)),
        );
        expect(await rentals.confirmPayment(rentals.draft!.id), isNull);
      }

      expect(gears.byId(gear.id)!.stock, 1);
      expect(gears.byId(gear.id)!.isAvailable, isTrue);

      // Last unit -> stock 0 and the catalog must mark it unavailable.
      await rentals.createOrder(
        gear: gears.byId(gear.id)!,
        renterName: 'Penyewa terakhir',
        renterPhone: '081234567899',
        startDate: today,
        endDate: today.add(const Duration(days: 1)),
      );
      final String lastOrderId = rentals.draft!.id;
      expect(await rentals.confirmPayment(lastOrderId), isNull);

      expect(gears.byId(gear.id)!.stock, 0);
      expect(gears.byId(gear.id)!.isAvailable, isFalse);
      expect(
        gears.availableGears.any((GearModel g) => g.id == gear.id),
        isFalse,
      );

      // No stock left -> the QRIS flow refuses a new order.
      expect(
        await rentals.createOrder(
          gear: gears.byId(gear.id)!,
          renterName: 'Kelebihan',
          renterPhone: '081234567890',
          startDate: today,
          endDate: today.add(const Duration(days: 1)),
        ),
        'Stok alat ini sedang tidak tersedia',
      );

      // Returning any unit brings stock back and re-enables the gear.
      final RentalModel toReturn =
          rentals.rentals.firstWhere((RentalModel r) => r.id == lastOrderId);
      final LateFeeResult? fee = await rentals.returnRental(
        toReturn,
        conditionPhotoAfter: '/tmp/sesudah.jpg',
        returnedAt: toReturn.endDate,
      );

      expect(fee, isNotNull);
      expect(fee!.lateFee, 0);
      expect(gears.byId(gear.id)!.stock, 1);
      expect(gears.byId(gear.id)!.isAvailable, isTrue);
      expect(
        gears.availableGears.any((GearModel g) => g.id == gear.id),
        isTrue,
      );
    });

    test('unpaid drafts never touch stock or persistence', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final GearModel gear = gears.byId('gear_006')!;
      final int stockBefore = gear.stock;
      final DateTime today = DateTime.now();

      await rentals.createOrder(
        gear: gear,
        renterName: 'Rama',
        renterPhone: '081234567890',
        startDate: today,
        endDate: today.add(const Duration(days: 2)),
      );

      expect(rentals.draft, isNotNull);
      expect(gears.byId(gear.id)!.stock, stockBefore);
      expect(rentals.rentals.length, 10);
      expect(rentals.totalSpent, greaterThan(0));

      rentals.discardDraft();
      expect(rentals.draft, isNull);
      expect(gears.byId(gear.id)!.stock, stockBefore);
    });
  });
}
