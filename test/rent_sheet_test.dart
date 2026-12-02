import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:outdoorly_app/core/providers/user_role_provider.dart';
import 'package:outdoorly_app/features/gear_catalog/models/gear_model.dart';
import 'package:outdoorly_app/features/gear_catalog/providers/gear_provider.dart';
import 'package:outdoorly_app/features/reminders/providers/reminder_provider.dart';
import 'package:outdoorly_app/features/rentals/providers/rental_provider.dart';
import 'package:outdoorly_app/features/rentals/widgets/rent_sheet.dart';

Widget wrap(Widget child, GearProvider gears) {
  final ReminderProvider reminders = ReminderProvider();

  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<UserRoleProvider>.value(value: UserRoleProvider()),
      ChangeNotifierProvider<GearProvider>.value(value: gears),
      ChangeNotifierProvider<ReminderProvider>.value(value: reminders),
      ChangeNotifierProvider<RentalProvider>.value(
        value: RentalProvider(gearCatalog: gears, reminders: reminders),
      ),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('RentSheet gear field', () {
    testWidgets('locked card replaces the dropdown when a gearId is passed', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      // Read-only item: no picker, the gear name + price/day are permanent.
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.text(gear.name), findsOneWidget);
      expect(find.textContaining('/hari'), findsWidgets);
      expect(find.textContaining('Deposit'), findsWidgets);
    });

    testWidgets('general entry point keeps the dropdown fallback', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();

      await tester.pumpWidget(wrap(const RentSheet(), gears));
      await tester.pumpAndSettle();

      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsNothing);
    });

    testWidgets('sold-out locked gear disables the QRIS CTA', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;
      await gears.adjustStock(gear, -gear.stock);
      expect(gears.byId(gear.id)!.stock, 0);

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stok habis'), findsWidgets);
      expect(find.text('Stok habis · coba alat lain'), findsOneWidget);
      expect(find.text('Lanjut ke pembayaran QRIS'), findsNothing);
    });
  });

  group('RentSheet quantity stepper', () {
    String counter(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('rent-qty-value'))).data!;

    testWidgets('defaults to one unit and shows the remaining stock', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first; // 35.000/hari, deposit 50.000

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jumlah unit'), findsOneWidget);
      expect(find.text('Sisa stok: ${gear.stock} unit'), findsOneWidget);
      expect(counter(tester), '1');
      expect(find.textContaining('x 1 unit x 1 hari'), findsOneWidget);
      expect(find.text('Deposit (Rp 50.000 x 1 unit)'), findsOneWidget);
      // 35.000 x 1 unit x 1 hari + 50.000 = 85.000
      expect(find.text('Rp 85.000'), findsOneWidget);
    });

    testWidgets('plus button raises the unit count and the totals', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('rent-qty-plus')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('rent-qty-plus')));
      await tester.pump();

      expect(counter(tester), '3');
      expect(find.textContaining('x 3 unit x 1 hari'), findsOneWidget);
      expect(find.text('Deposit (Rp 50.000 x 3 unit)'), findsOneWidget);
      // 35.000 x 3 unit x 1 hari = 105.000 · deposit 50.000 x 3 = 150.000
      expect(find.text('Rp 105.000'), findsOneWidget);
      expect(find.text('Rp 150.000'), findsOneWidget);
      expect(find.text('Rp 255.000'), findsOneWidget);
    });

    testWidgets('minus is disabled at one unit', (WidgetTester tester) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('rent-qty-minus')));
      await tester.pump();

      expect(counter(tester), '1');
    });

    testWidgets('warns when the stock ceiling is reached', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first; // stock 5

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      for (int i = 1; i < gear.stock; i++) {
        await tester.tap(find.byKey(const Key('rent-qty-plus')));
        await tester.pump();
      }
      expect(counter(tester), '${gear.stock}');

      await tester.tap(find.byKey(const Key('rent-qty-plus')));
      await tester.pump();

      expect(counter(tester), '${gear.stock}');
      expect(find.text('Maksimal stok tercapai'), findsOneWidget);
    });

    testWidgets('sold-out gear pins the counter to zero and disables the CTA', (
      WidgetTester tester,
    ) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;
      await gears.adjustStock(gear, -gear.stock);
      expect(gears.byId(gear.id)!.stock, 0);

      await tester.pumpWidget(
        wrap(RentSheet(preselectedGearId: gear.id), gears),
      );
      await tester.pumpAndSettle();

      expect(counter(tester), '0');
      expect(find.text('Sisa stok: 0 unit'), findsOneWidget);
      expect(find.text('Stok habis · coba alat lain'), findsOneWidget);
      expect(find.text('Lanjut ke pembayaran QRIS'), findsNothing);

      // The buttons stay inert with no stock left.
      await tester.tap(find.byKey(const Key('rent-qty-plus')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('rent-qty-minus')));
      await tester.pump();
      expect(counter(tester), '0');
    });
  });
}
