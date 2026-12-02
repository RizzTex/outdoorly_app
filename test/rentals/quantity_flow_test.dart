import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/features/gear_catalog/models/gear_model.dart';
import 'package:outdoorly_app/features/gear_catalog/providers/gear_provider.dart';
import 'package:outdoorly_app/features/reminders/providers/reminder_provider.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/providers/rental_provider.dart';

void main() {
  group('Multi-unit rentals', () {
    late GearProvider gears;
    late RentalProvider rentals;
    late DateTime today;

    setUp(() {
      gears = GearProvider();
      rentals = RentalProvider(
        gearCatalog: gears,
        reminders: ReminderProvider(),
      );
      today = DateTime.now();
    });

    Future<String?> order({
      required String gearId,
      int quantity = 1,
      int days = 1,
    }) {
      return rentals.createOrder(
        gear: gears.byId(gearId)!,
        renterName: 'Rama',
        renterPhone: '081234567890',
        startDate: today,
        endDate: today.add(Duration(days: days)),
        quantity: quantity,
      );
    }

    test('seed rentals default to a single unit', () {
      expect(rentals.rentals, isNotEmpty);
      expect(rentals.rentals.every((RentalModel r) => r.quantity == 1), isTrue);
    });

    test('createOrder multiplies the price and the deposit per unit', () async {
      final GearModel gear = gears.byId(
        'gear_002',
      )!; // 28.000/hari, deposit 40.000
      expect(await order(gearId: gear.id, quantity: 2), isNull);

      final RentalModel draft = rentals.draft!;
      expect(draft.quantity, 2);
      expect(draft.durationDays, 1);
      // 28.000 x 2 unit x 1 hari = 56.000 · deposit 40.000 x 2 = 80.000
      expect(draft.depositFee, 80000);
      expect(draft.totalPrice, 136000);
      // A draft never reserves stock.
      expect(gears.byId(gear.id)!.stock, 3);
    });

    test('confirmPayment deducts the units, return hands them back', () async {
      final GearModel gear = gears.byId('gear_001')!; // stock 5
      expect(await order(gearId: gear.id, quantity: 3), isNull);
      final String orderId = rentals.draft!.id;

      expect(await rentals.confirmPayment(orderId), isNull);
      expect(gears.byId(gear.id)!.stock, 2);

      final RentalModel saved = rentals.rentals.firstWhere(
        (RentalModel r) => r.id == orderId,
      );
      expect(saved.quantity, 3);
      expect(saved.depositFee, gear.depositFee * 3);

      await rentals.returnRental(
        saved,
        conditionPhotoAfter: '/tmp/sesudah.jpg',
        returnedAt: saved.endDate,
      );
      expect(gears.byId(gear.id)!.stock, 5);
    });

    test('quantity above the stock is refused', () async {
      final GearModel gear = gears.byId('gear_002')!; // stock 3

      expect(await order(gearId: gear.id, quantity: 4), 'Stok tersisa 3 unit');
      expect(rentals.draft, isNull);
      expect(gears.byId(gear.id)!.stock, 3);
    });

    test('quantity below one is refused', () async {
      expect(
        await order(gearId: 'gear_001', quantity: 0),
        'Jumlah unit minimal 1',
      );
      expect(rentals.draft, isNull);
    });

    test('confirmPayment re-checks the stock for the requested units', () async {
      final GearModel gear = gears.byId('gear_006')!; // stock 10
      expect(await order(gearId: gear.id, quantity: 4), isNull);
      final String orderId = rentals.draft!.id;

      // Stock shrinks elsewhere (vendor edit / another transaction).
      await gears.adjustStock(gears.byId(gear.id)!, -8);
      expect(gears.byId(gear.id)!.stock, 2);

      expect(
        await rentals.confirmPayment(orderId),
        'Stok tidak cukup untuk 4 unit',
      );
      expect(gears.byId(gear.id)!.stock, 2);

      // The draft survives and can still be thrown away without stock changes.
      expect(rentals.draft, isNotNull);
      rentals.discardDraft(orderId);
      expect(rentals.draft, isNull);
      expect(gears.byId(gear.id)!.stock, 2);
    });
  });
}
