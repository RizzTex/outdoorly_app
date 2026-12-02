import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:outdoorly_app/core/providers/user_role_provider.dart';
import 'package:outdoorly_app/features/gear_catalog/models/gear_model.dart';
import 'package:outdoorly_app/features/gear_catalog/providers/gear_provider.dart';
import 'package:outdoorly_app/features/reminders/models/reminder_model.dart';
import 'package:outdoorly_app/features/reminders/providers/reminder_provider.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/providers/rental_provider.dart';
import 'package:outdoorly_app/features/rentals/utils/late_fee_calculator.dart';
import 'package:outdoorly_app/features/rentals/utils/order_id_generator.dart';
import 'package:outdoorly_app/main.dart';

Widget buildApp({
  GearProvider? gears,
  ReminderProvider? reminders,
  RentalProvider? rentals,
  UserRoleProvider? role,
}) {
  final GearProvider gearProvider = gears ?? GearProvider();
  final ReminderProvider reminderProvider = reminders ?? ReminderProvider();
  final RentalProvider rentalProvider = rentals ??
      RentalProvider(
        gearCatalog: gearProvider,
        reminders: reminderProvider,
      );
  final UserRoleProvider roleProvider = role ?? UserRoleProvider();

  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<UserRoleProvider>.value(value: roleProvider),
      ChangeNotifierProvider<GearProvider>.value(value: gearProvider),
      ChangeNotifierProvider<ReminderProvider>.value(value: reminderProvider),
      ChangeNotifierProvider<RentalProvider>.value(value: rentalProvider),
    ],
    child: const MaterialApp(home: AppShell()),
  );
}

void main() {
  group('Provider rules', () {
    test('seed data matches the blueprint', () {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      expect(gears.gears.length, 6);
      expect(rentals.activeCount, 3);
      expect(rentals.finishedCount, 7);
      expect(reminders.reminders.length, 2);
    });

    test('createOrder builds a pending draft without touching stock', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final GearModel gear = gears.gears.first;
      final int stockBefore = gear.stock;
      final DateTime today = DateTime.now();

      final String? error = await rentals.createOrder(
        gear: gear,
        renterName: '  Rama  ',
        renterPhone: '081234567890',
        startDate: today,
        endDate: today.add(const Duration(days: 2)),
      );

      expect(error, isNull);
      expect(rentals.draft, isNotNull);
      expect(rentals.draft!.status, RentalModel.statusPendingPayment);
      expect(OrderIdGenerator.isValid(rentals.draft!.id), isTrue);
      expect(rentals.draft!.renterName, 'Rama');
      expect(rentals.draft!.renterPhone, '6281234567890');
      expect(rentals.draft!.gearId, gear.id);
      expect(gears.byId(gear.id)!.stock, stockBefore);
      expect(rentals.activeCount, 3);
      expect(rentals.rentals.any((RentalModel r) => r.isPendingPayment), isFalse);
    });

    test('confirmPayment activates the order, decrements stock, adds reminder',
        () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final GearModel gear = gears.gears.first;
      final int stockBefore = gear.stock;
      final DateTime today = DateTime.now();

      await rentals.createOrder(
        gear: gear,
        renterName: 'Rama',
        renterPhone: '081234567890',
        startDate: today,
        endDate: today.add(const Duration(days: 2)),
        conditionPhotoBefore: '/tmp/sebelum.jpg',
      );
      final String orderId = rentals.draft!.id;

      final String? payError = await rentals.confirmPayment(orderId);
      expect(payError, isNull);
      expect(rentals.draft, isNull);
      expect(gears.byId(gear.id)!.stock, stockBefore - 1);
      expect(rentals.activeCount, 4);
      expect(reminders.reminders.length, 3);

      final RentalModel saved =
          rentals.rentals.firstWhere((RentalModel r) => r.id == orderId);
      expect(saved.status, RentalModel.statusActive);
      expect(saved.paymentTimestamp, isNotNull);
      expect(saved.durationDays, 2);
      expect(saved.depositFee, gear.depositFee);
      expect(saved.quantity, 1);
      expect(saved.conditionPhotoBefore, '/tmp/sebelum.jpg');
      // 2 days -> no bundle discount yet.
      expect(saved.discountAmount, 0);
      expect(saved.totalPrice, gear.pricePerDay * 2 + gear.depositFee);
    });

    test('createOrder validates renter name, phone and stock', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final GearModel gear = gears.gears.first;
      final DateTime today = DateTime.now();

      expect(
        await rentals.createOrder(
          gear: gear,
          renterName: '   ',
          renterPhone: '081234567890',
          startDate: today,
          endDate: today,
        ),
        'Nama penyewa wajib diisi',
      );

      expect(
        await rentals.createOrder(
          gear: gear,
          renterName: 'Sinta',
          renterPhone: 'abc',
          startDate: today,
          endDate: today,
        ),
        'Nomor WhatsApp tidak valid',
      );

      final GearModel emptyGear = gear.copyWith(stock: 0, isAvailable: false);
      expect(
        await rentals.createOrder(
          gear: emptyGear,
          renterName: 'Sinta',
          renterPhone: '081234567890',
          startDate: today,
          endDate: today,
        ),
        'Stok alat ini sedang tidak tersedia',
      );

      expect(
        await rentals.createOrder(
          gear: gear,
          renterName: 'Sinta',
          renterPhone: '081234567890',
          startDate: today,
          endDate: today.subtract(const Duration(days: 1)),
        ),
        'Tanggal kembali tidak boleh sebelum tanggal ambil',
      );

      expect(rentals.draft, isNull);
    });

    test('3-day rental gets the 10% bundle discount', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final GearModel gear = gears.gears.first;
      final DateTime today = DateTime.now();

      await rentals.createOrder(
        gear: gear,
        renterName: 'Rama',
        renterPhone: '081234567890',
        startDate: today,
        endDate: today.add(const Duration(days: 3)),
      );

      final RentalModel draft = rentals.draft!;
      final double subtotal = gear.pricePerDay * 3;
      expect(draft.durationDays, 3);
      expect(draft.discountAmount, subtotal * 0.10);
      expect(draft.totalPrice, subtotal - subtotal * 0.10 + gear.depositFee);

      final int stockBefore = gears.byId(gear.id)!.stock;
      rentals.discardDraft(draft.id);
      expect(rentals.draft, isNull);
      expect(gears.byId(gear.id)!.stock, stockBefore);
    });

    test('returnRental restores stock and deactivates the reminder', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final RentalModel target = rentals.activeRentals
          .firstWhere((RentalModel r) => r.id == 'rent_101');
      final GearModel gear = gears.byId(target.gearId)!;
      final int stockBefore = gear.stock;

      final LateFeeResult fee = (await rentals.returnRental(
        target,
        conditionPhotoAfter: '/tmp/sesudah.jpg',
        returnedAt: target.endDate,
      ))!;

      expect(fee.overdueDays, 0);
      expect(fee.lateFee, 0);
      expect(fee.depositRefund, target.depositFee);

      final RentalModel updated =
          rentals.rentals.firstWhere((RentalModel r) => r.id == target.id);
      expect(updated.status, RentalModel.statusReturned);
      expect(updated.conditionPhotoAfter, '/tmp/sesudah.jpg');
      expect(updated.lateFee, 0);
      expect(gears.byId(gear.id)!.stock, stockBefore + 1);

      final String suffix = ReminderProvider.referenceOf(target.id);
      final Iterable<ReminderModel> related = reminders.reminders
          .where((ReminderModel r) => r.title.contains('#$suffix'));
      expect(related.every((ReminderModel r) => !r.isActive), isTrue);
    });

    test('late return deducts the penalty from the deposit', () async {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final RentalModel late = rentals.activeRentals
          .firstWhere((RentalModel r) => r.id == 'rent_103');
      final GearModel gear = gears.byId(late.gearId)!;
      final int stockBefore = gear.stock;
      final DateTime returnedAt = late.endDate.add(const Duration(days: 2));

      final LateFeeResult fee = (await rentals.returnRental(
        late,
        conditionPhotoAfter: '/tmp/sesudah.jpg',
        returnedAt: returnedAt,
      ))!;

      expect(fee.overdueDays, 2);
      expect(fee.lateFee, late.pricePerDay * 2);
      expect(fee.exceedsDeposit, fee.lateFee > late.depositFee);
      expect(fee.depositRefund, 0);
      expect(gears.byId(gear.id)!.stock, stockBefore + 1);

      final RentalModel updated =
          rentals.rentals.firstWhere((RentalModel r) => r.id == late.id);
      expect(updated.lateFee, late.pricePerDay * 2);
      expect(updated.depositRefund, 0);
    });

    test('category counts power the analytics breakdown', () {
      final GearProvider gears = GearProvider();
      final ReminderProvider reminders = ReminderProvider();
      final RentalProvider rentals = RentalProvider(
        gearCatalog: gears,
        reminders: reminders,
      );

      final Map<String, int> counts = rentals.categoryCounts;
      expect(counts.values.fold<int>(0, (int a, int b) => a + b), 10);
      expect(counts.containsKey('Tenda'), isTrue);
      expect(counts['Tenda'], 4);
    });

    testWidgets('AppShell renders the dashboard and switches tabs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Outdoorly'), findsOneWidget);
      expect(find.text('Explore more, own less.'), findsOneWidget);
      expect(find.text('Sewa aktif'), findsOneWidget);
      expect(find.text('Aksi cepat'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);

      await tester.tap(find.text('Katalog'));
      await tester.pumpAndSettle();
      expect(find.text('Katalog alat'), findsOneWidget);
      expect(find.text('Tenda Dome Kapasitas 4 Orang'), findsWidgets);

      await tester.tap(find.text('Pengingat'));
      await tester.pumpAndSettle();
      expect(find.text('Pengingat kembali'), findsWidgets);
    });
  });
}
