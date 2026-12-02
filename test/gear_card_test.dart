import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:outdoorly_app/core/providers/user_role_provider.dart';
import 'package:outdoorly_app/features/gear_catalog/models/gear_model.dart';
import 'package:outdoorly_app/features/gear_catalog/widgets/gear_card.dart';

GearModel buildGear({int stock = 5, bool isAvailable = true}) {
  return GearModel(
    id: 'gear_001',
    name: 'Tenda Dome Kapasitas 4 Orang',
    category: 'Tenda',
    pricePerDay: 35000,
    depositFee: 50000,
    stock: stock,
    isAvailable: isAvailable,
  );
}

/// Bounded box mimics one cell of the 2-column grid (`aspectRatio: 0.70`).
Widget buildCard({
  required UserRoleProvider role,
  required GearModel gear,
  VoidCallback? onRent,
  VoidCallback? onEdit,
}) {
  return ChangeNotifierProvider<UserRoleProvider>.value(
    value: role,
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 180,
            height: 257,
            child: GearCard(
              gear: gear,
              onRent: onRent ?? () {},
              onEdit: onEdit ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('GearCard customer mode', () {
    testWidgets('primary CTA opens the rent flow', (WidgetTester tester) async {
      int rentals = 0;
      await tester.pumpWidget(
        buildCard(
          role: UserRoleProvider(),
          gear: buildGear(),
          onRent: () => rentals++,
        ),
      );

      expect(find.text('+ Sewa'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      // Vendor affordance stays hidden.
      expect(find.text('Edit'), findsNothing);

      await tester.tap(find.text('+ Sewa'));
      await tester.pump();

      expect(rentals, 1);
    });

    testWidgets('sold-out gear shows a disabled Stok Habis CTA',
        (WidgetTester tester) async {
      int rentals = 0;
      await tester.pumpWidget(
        buildCard(
          role: UserRoleProvider(),
          gear: buildGear(stock: 0, isAvailable: false),
          onRent: () => rentals++,
        ),
      );

      expect(find.text('Stok Habis'), findsOneWidget);
      expect(find.text('+ Sewa'), findsNothing);

      await tester.tap(find.text('Stok Habis'));
      await tester.pump();

      expect(rentals, 0);
    });
  });

  group('GearCard vendor mode', () {
    testWidgets('CTA edits the gear instead of renting it',
        (WidgetTester tester) async {
      final UserRoleProvider role = UserRoleProvider()
        ..switchRole(UserRole.vendor);
      int edits = 0;
      int rentals = 0;

      await tester.pumpWidget(
        buildCard(
          role: role,
          gear: buildGear(),
          onRent: () => rentals++,
          onEdit: () => edits++,
        ),
      );

      expect(find.text('Edit'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      expect(find.text('+ Sewa'), findsNothing);

      await tester.tap(find.text('Edit'));
      await tester.pump();

      expect(edits, 1);
      expect(rentals, 0);
    });

    testWidgets('edit stays available when the stock is empty',
        (WidgetTester tester) async {
      final UserRoleProvider role = UserRoleProvider()
        ..switchRole(UserRole.vendor);
      int edits = 0;

      await tester.pumpWidget(
        buildCard(
          role: role,
          gear: buildGear(stock: 0, isAvailable: false),
          onEdit: () => edits++,
        ),
      );

      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Stok Habis'), findsNothing);

      await tester.tap(find.text('Edit'));
      await tester.pump();

      expect(edits, 1);
    });
  });

  testWidgets('role switch re-labels the CTA in place',
      (WidgetTester tester) async {
    final UserRoleProvider role = UserRoleProvider();
    await tester.pumpWidget(buildCard(role: role, gear: buildGear()));

    expect(find.text('+ Sewa'), findsOneWidget);

    role.switchRole(UserRole.vendor);
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('+ Sewa'), findsNothing);
  });
}
