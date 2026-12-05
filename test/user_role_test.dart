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

      // Dashboard quick actions on the visible tab.
      expect(find.text('Sewa alat'), findsOneWidget);
      expect(find.text('Tambah stok alat'), findsNothing);

      // Catalog header.
      await tester.tap(find.text('Katalog'));
      await tester.pumpAndSettle();
      expect(find.text('Katalog alat'), findsOneWidget);
      expect(find.text('Stok baru'), findsNothing);
      // Customer CTA on the gear cards.
      expect(find.text('+ Sewa'), findsWidgets);
      expect(find.text('Edit'), findsNothing);
    });

    testWidgets(
        'profile sheet shows fixed active role without switcher, and vendor '
        'role unlocks vendor UI', (
      WidgetTester tester,
    ) async {
      final UserRoleProvider role = UserRoleProvider();
      await tester.pumpWidget(buildHarness(role: role));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();

      // Profile sheet content: fixed role, no live role switcher.
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Rama'), findsOneWidget);
      expect(find.text('Akun aktif'), findsOneWidget);
      expect(find.text('Customer Mode'), findsOneWidget);
      expect(find.text('Mode aplikasi'), findsNothing);
      expect(find.text('Vendor Mode'), findsNothing);
      expect(find.text('Keluar'), findsOneWidget);

      // Close through the sheet's close button (always reachable).
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Switching via provider (as AuthGate does for a vendor account)
      // reveals vendor actions without restart.
      role.switchRole(UserRole.vendor);
      await tester.pumpAndSettle();

      expect(find.text('Tambah stok alat'), findsOneWidget);

      await tester.tap(find.text('Katalog'));
      await tester.pumpAndSettle();
      expect(find.text('Stok baru'), findsOneWidget);
      // Vendor CTA replaces the rent button on every gear card.
      expect(find.text('Edit'), findsWidgets);
      expect(find.text('+ Sewa'), findsNothing);
    });

    testWidgets('Sewaan & Pengingat headers have no redundant add buttons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sewaan'));
      await tester.pumpAndSettle();
      expect(find.text('Sewaan'), findsWidgets); // dock label
      expect(find.text('Sewaan Saya'), findsOneWidget); // customer header
      expect(find.text('Aktif (3)'), findsOneWidget);
      expect(find.text('Selesai (7)'), findsOneWidget);
      expect(find.text('+ Sewa'), findsNothing);

      await tester.tap(find.text('Pengingat'));
      await tester.pumpAndSettle();
      expect(find.text('Pengingat kembali'), findsOneWidget);
      expect(find.text('Tambah'), findsNothing);
    });

    testWidgets('rentals header & card actions follow the active role', (
      WidgetTester tester,
    ) async {
      final UserRoleProvider role = UserRoleProvider();
      await tester.pumpWidget(buildHarness(role: role));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sewaan'));
      await tester.pumpAndSettle();

      // Customer copy.
      expect(find.text('Sewaan Saya'), findsOneWidget);
      expect(find.text('Daftar Transaksi Masuk'), findsNothing);
      expect(find.text('Kembalikan alat'), findsWidgets);
      expect(find.text('Tiket QR'), findsWidgets);
      expect(find.text('WA Admin'), findsWidgets);
      expect(find.text('Terima & Periksa Alat'), findsNothing);
      expect(find.text('WA Penyewa'), findsNothing);

      // Vendor copy, switched live (no restart).
      role.switchRole(UserRole.vendor);
      await tester.pumpAndSettle();

      expect(find.text('Daftar Transaksi Masuk'), findsOneWidget);
      expect(find.text('Sewaan Saya'), findsNothing);
      expect(find.text('Terima & Periksa Alat'), findsWidgets);
      expect(find.text('Cek Tiket QR'), findsWidgets);
      expect(find.text('WA Penyewa'), findsWidgets);
      expect(find.text('Kembalikan alat'), findsNothing);
    });
  });
}
