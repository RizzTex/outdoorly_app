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
}
