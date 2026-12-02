import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:outdoorly_app/core/providers/user_role_provider.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/widgets/rental_card.dart';

RentalModel buildRental({
  String status = RentalModel.statusActive,
  int quantity = 1,
}) {
  final DateTime now = DateTime.now();
  return RentalModel(
    id: 'OUT-20261201-8X9A',
    renterName: 'Rama',
    renterPhone: '081234567890',
    gearId: 'gear_001',
    gearTitle: 'Tenda Dome Kapasitas 4 Orang',
    startDate: now.subtract(const Duration(days: 1)),
    endDate: now.add(const Duration(days: 1)),
    durationDays: 2,
    pricePerDay: 35000,
    totalPrice: 120000,
    depositFee: 50000,
    status: status,
    quantity: quantity,
  );
}

Widget buildCard({
  required UserRoleProvider role,
  required RentalModel rental,
  VoidCallback? onInspect,
  VoidCallback? onTicket,
  VoidCallback? onContact,
}) {
  return ChangeNotifierProvider<UserRoleProvider>.value(
    value: role,
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: RentalCard(
            rental: rental,
            onInspect: onInspect ?? () {},
            onTicket: onTicket ?? () {},
            onContact: onContact ?? () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('RentalCard customer mode', () {
    testWidgets('shows return, own ticket and admin WhatsApp actions',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildCard(role: UserRoleProvider(), rental: buildRental()),
      );

      expect(find.text('Kembalikan alat'), findsOneWidget);
      expect(find.text('Tiket QR'), findsOneWidget);
      expect(find.text('WA Admin'), findsOneWidget);

      // Vendor-only affordances stay hidden.
      expect(find.text('Terima & Periksa Alat'), findsNothing);
      expect(find.text('Cek Tiket QR'), findsNothing);
      expect(find.text('WA Penyewa'), findsNothing);
      expect(find.textContaining('WA: 0812'), findsNothing);
    });

    testWidgets('returned rental hides the main action',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildCard(
          role: UserRoleProvider(),
          rental: buildRental(status: RentalModel.statusReturned),
        ),
      );

      expect(find.text('Kembalikan alat'), findsNothing);
      expect(find.text('Tiket QR'), findsOneWidget);
      expect(find.text('WA Admin'), findsOneWidget);
    });
  });

  group('RentalCard vendor mode', () {
    testWidgets('shows hand-over inspection, ticket check and renter WhatsApp',
        (WidgetTester tester) async {
      final UserRoleProvider role = UserRoleProvider()
        ..switchRole(UserRole.vendor);

      await tester.pumpWidget(buildCard(role: role, rental: buildRental()));

      expect(find.text('Terima & Periksa Alat'), findsOneWidget);
      expect(find.text('Cek Tiket QR'), findsOneWidget);
      expect(find.text('WA Penyewa'), findsOneWidget);

      // Renter phone becomes visible so the vendor can reach them.
      expect(find.text('WA: 0812-3456-7890'), findsOneWidget);

      // Customer-only affordances stay hidden.
      expect(find.text('Kembalikan alat'), findsNothing);
      expect(find.text('Tiket QR'), findsNothing);
      expect(find.text('WA Admin'), findsNothing);
    });

    testWidgets('returned rental keeps only the secondary actions',
        (WidgetTester tester) async {
      final UserRoleProvider role = UserRoleProvider()
        ..switchRole(UserRole.vendor);

      await tester.pumpWidget(
        buildCard(
          role: role,
          rental: buildRental(status: RentalModel.statusReturned),
        ),
      );

      expect(find.text('Terima & Periksa Alat'), findsNothing);
      expect(find.text('Cek Tiket QR'), findsOneWidget);
      expect(find.text('WA Penyewa'), findsOneWidget);
    });
  });

  testWidgets('main action forwards to the inspection callback',
      (WidgetTester tester) async {
    int inspections = 0;
    await tester.pumpWidget(
      buildCard(
        role: UserRoleProvider(),
        rental: buildRental(),
        onInspect: () => inspections++,
      ),
    );

    await tester.tap(find.text('Kembalikan alat'));
    await tester.pump();

    expect(inspections, 1);
  });

  testWidgets('role switch re-labels the card in place',
      (WidgetTester tester) async {
    final UserRoleProvider role = UserRoleProvider();
    await tester.pumpWidget(buildCard(role: role, rental: buildRental()));

    expect(find.text('Kembalikan alat'), findsOneWidget);

    role.switchRole(UserRole.vendor);
    await tester.pumpAndSettle();

    expect(find.text('Terima & Periksa Alat'), findsOneWidget);
    expect(find.text('Kembalikan alat'), findsNothing);
  });

  testWidgets('multi-unit rental shows the unit count next to the duration',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildCard(
        role: UserRoleProvider(),
        rental: buildRental(quantity: 2),
      ),
    );

    expect(find.text('2 unit · 2 hari'), findsOneWidget);
  });

  testWidgets('single-unit rental keeps the compact duration label',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildCard(role: UserRoleProvider(), rental: buildRental()),
    );

    expect(find.text('2 hari'), findsOneWidget);
    expect(find.textContaining('unit ·'), findsNothing);
  });
}
