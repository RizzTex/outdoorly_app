import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:outdoorly_app/features/gear_catalog/models/gear_model.dart';
import 'package:outdoorly_app/features/gear_catalog/providers/gear_provider.dart';
import 'package:outdoorly_app/features/gear_catalog/widgets/add_gear_sheet.dart';

/// Scaffold exposing the two real entry points (add & edit).
Widget buildApp(GearProvider gears) {
  return ChangeNotifierProvider<GearProvider>.value(
    value: gears,
    child: MaterialApp(
      home: Builder(
        builder: (BuildContext context) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () => showAddGearSheet(context),
                    child: const Text('Buka tambah'),
                  ),
                  ElevatedButton(
                    onPressed: () => showAddGearSheet(
                      context,
                      gearToEdit: gears.gears.first,
                    ),
                    child: const Text('Buka edit'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

Future<void> pumpApp(WidgetTester tester, GearProvider gears) async {
  // Roomier logical surface (360×800) so the whole sheet fits without scrolling.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(buildApp(gears));
}

void main() {
  group('GearProvider.updateGear', () {
    test('replaces the editable fields of an existing gear', () async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;
      final int total = gears.gears.length;

      final String? error = await gears.updateGear(
        gear.copyWith(
          name: 'Tenda Dome 6 Orang',
          pricePerDay: 42000,
          depositFee: 60000,
          stock: 3,
        ),
      );

      expect(error, isNull);
      final GearModel updated = gears.byId(gear.id)!;
      expect(updated.name, 'Tenda Dome 6 Orang');
      expect(updated.pricePerDay, 42000);
      expect(updated.depositFee, 60000);
      expect(updated.stock, 3);
      expect(gears.gears.length, total); // edit never adds a duplicate
    });

    test('empty stock forces the gear unavailable', () async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;

      await gears.updateGear(gear.copyWith(stock: 0, isAvailable: true));

      expect(gears.byId(gear.id)!.stock, 0);
      expect(gears.byId(gear.id)!.isAvailable, isFalse);
    });

    test('rejects unknown gear and invalid values', () async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;

      expect(
        await gears.updateGear(
          GearModel(
            id: 'gear_x',
            name: 'Tenda',
            category: 'Tenda',
            pricePerDay: 1000,
            depositFee: 0,
            stock: 1,
          ),
        ),
        'Alat tidak ditemukan',
      );
      expect(
        await gears.updateGear(gear.copyWith(name: '   ')),
        'Nama alat wajib diisi',
      );
      expect(
        await gears.updateGear(gear.copyWith(pricePerDay: 0)),
        'Harga per hari harus lebih dari 0',
      );
    });
  });

  group('AddGearSheet', () {
    testWidgets('edit mode is pre-filled and saves the changes',
        (WidgetTester tester) async {
      final GearProvider gears = GearProvider();
      final GearModel gear = gears.gears.first;

      await pumpApp(tester, gears);
      await tester.tap(find.text('Buka edit'));
      await tester.pumpAndSettle();

      // Edit copy.
      expect(find.text('Edit Alat Katalog'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('Tambah stok alat'), findsNothing);

      // Pre-filled controllers (name, price, deposit, stock).
      final List<TextFormField> fields = tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .toList(growable: false);
      expect(fields[0].controller!.text, gear.name);
      expect(fields[1].controller!.text, '35000');
      expect(fields[2].controller!.text, '50000');
      expect(fields[3].controller!.text, '${gear.stock}');

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Tenda Dome 6 Orang',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '42000');
      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Alat Katalog'), findsNothing); // sheet closed
      final GearModel updated = gears.byId(gear.id)!;
      expect(updated.name, 'Tenda Dome 6 Orang');
      expect(updated.pricePerDay, 42000);
      expect(gears.gears.length, 6); // no duplicate gear added
    });

    testWidgets('add mode keeps the original copy',
        (WidgetTester tester) async {
      final GearProvider gears = GearProvider();

      await pumpApp(tester, gears);
      await tester.tap(find.text('Buka tambah'));
      await tester.pumpAndSettle();

      expect(find.text('Tambah stok alat'), findsOneWidget);
      expect(find.text('Simpan alat'), findsOneWidget);
      expect(find.text('Edit Alat Katalog'), findsNothing);
    });
  });
}
