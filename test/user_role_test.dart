import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:outdoorly_app/core/providers/user_role_provider.dart';
import 'package:outdoorly_app/features/gear_catalog/providers/gear_provider.dart';
import 'package:outdoorly_app/features/reminders/providers/reminder_provider.dart';
import 'package:outdoorly_app/features/rentals/providers/rental_provider.dart';
import 'package:outdoorly_app/main.dart';

/// App shell wired with an injectable [UserRoleProvider].
Widget buildHarness({UserRoleProvider? role}) {
  final GearProvider gears = GearProvider();
  final ReminderProvider reminders = ReminderProvider();
  final RentalProvider rentals = RentalProvider(
    gearCatalog: gears,
    reminders: reminders,
  );

  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<UserRoleProvider>.value(
        value: role ?? UserRoleProvider(),
      ),
      ChangeNotifierProvider<GearProvider>.value(value: gears),
      ChangeNotifierProvider<ReminderProvider>.value(value: reminders),
      ChangeNotifierProvider<RentalProvider>.value(value: rentals),
    ],
    child: const MaterialApp(home: AppShell()),
  );
}

void main() {
  group('UserRoleProvider', () {
    test('defaults to customer', () {
      final UserRoleProvider role = UserRoleProvider();

      expect(role.role, UserRole.customer);
      expect(role.isCustomer, isTrue);
      expect(role.isVendor, isFalse);
      expect(role.roleLabel, 'Pelanggan');
    });

    test('switchRole notifies and flips the helpers', () {
      final UserRoleProvider role = UserRoleProvider();
      int notifications = 0;
      role.addListener(() => notifications++);

      role.switchRole(UserRole.vendor);

      expect(notifications, 1);
      expect(role.isVendor, isTrue);
      expect(role.isCustomer, isFalse);
      expect(role.roleLabel, 'Penyedia Sewaan');

      // Switching to the same role is a no-op (no extra rebuilds).
      role.switchRole(UserRole.vendor);
      expect(notifications, 1);
    });

    test('toggle alternates between the two roles', () {
      final UserRoleProvider role = UserRoleProvider();

      role.toggle();
      expect(role.isVendor, isTrue);

      role.toggle();
      expect(role.isCustomer, isTrue);
    });
  });

  group('Role based UI', () {
    testWidgets('customer mode hides vendor-only actions', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      // Catalog header + dashboard quick action.
      expect(find.text('Stok baru'), findsNothing);
      expect(find.text('Tambah stok alat'), findsNothing);
      expect(find.text('Sewa alat'), findsOneWidget);
    });

    testWidgets('profile sheet switches the role live, without restart', (
      WidgetTester tester,
    ) async {
      final UserRoleProvider role = UserRoleProvider();
      await tester.pumpWidget(buildHarness(role: role));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();

      // Profile sheet content.
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Rama'), findsOneWidget);
      expect(find.text('Akun aktif'), findsOneWidget);
      expect(find.text('Customer Mode'), findsOneWidget);
      expect(find.text('Vendor Mode'), findsOneWidget);

      await tester.tap(find.text('Penyedia Sewaan'));
      await tester.pumpAndSettle();

      expect(role.isVendor, isTrue);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      // Same widget tree, no restart: vendor actions are now on screen.
      expect(find.text('Stok baru'), findsOneWidget);
      expect(find.text('Tambah stok alat'), findsOneWidget);
    });
  });
}
