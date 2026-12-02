import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/app/config/app_config.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/utils/whatsapp_launcher.dart';

RentalModel buildRental({
  String phone = '6281234567890',
  DateTime? endDate,
  int quantity = 1,
}) {
  final DateTime start = DateTime(2026, 12, 1);
  return RentalModel(
    id: 'OUT-20261201-8X9A',
    renterName: 'Rama',
    renterPhone: phone,
    gearId: 'gear_001',
    gearTitle: 'Tenda Dome Kapasitas 4 Orang',
    startDate: start,
    endDate: endDate ?? start.add(const Duration(days: 2)),
    durationDays: 2,
    pricePerDay: 35000,
    totalPrice: 120000,
    depositFee: 50000,
    quantity: quantity,
    status: RentalModel.statusActive,
  );
}

void main() {
  group('WhatsAppLauncher', () {
    test('message carries order id, gear, period and total', () {
      final String message = WhatsAppLauncher.buildMessage(buildRental());

      expect(message.contains('*No. Order:* OUT-20261201-8X9A'), isTrue);
      expect(message.contains('*Barang:* Tenda Dome Kapasitas 4 Orang'), isTrue);
      expect(message.contains('*Periode:* 1 Desember 2026 s/d 3 Desember 2026'),
          isTrue);
      expect(message.contains('(2 Hari)'), isTrue);
      expect(message.contains('*Total Bayar (QRIS):* Rp 120.000'), isTrue);
    });

    test('message mentions how many units are rented', () {
      final String message =
          WhatsAppLauncher.buildMessage(buildRental(quantity: 3));

      expect(
        message.contains('*Barang:* Tenda Dome Kapasitas 4 Orang (3 unit)'),
        isTrue,
      );
    });

    test('deep link targets wa.me with an encoded text parameter', () {
      final Uri uri = WhatsAppLauncher.buildUri(buildRental());

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/${AppConfig.adminWhatsAppNumber}');
      expect(uri.queryParameters['text']!.contains('OUT-20261201-8X9A'), isTrue);
      expect(uri.toString().startsWith('https://wa.me/'), isTrue);
      // Spaces/newlines must be percent-encoded, never raw.
      expect(uri.toString().contains(' '), isFalse);
    });

    test('custom number and message are respected', () {
      final Uri uri = WhatsAppLauncher.buildUri(
        buildRental(),
        number: '628111222333',
        message: 'Halo',
      );

      expect(uri.path, '/628111222333');
      expect(uri.queryParameters['text'], 'Halo');
    });

    test('renter message greets the renter about their order', () {
      final String message = WhatsAppLauncher.buildRenterMessage(
        buildRental(endDate: DateTime.now().add(const Duration(days: 2))),
      );

      expect(message.contains('Halo kak *Rama*'), isTrue);
      expect(message.contains('*Tenda Dome Kapasitas 4 Orang*'), isTrue);
      expect(message.contains('Order #OUT-20261201-8X9A'), isTrue);
      expect(message.contains('dijadwalkan kembali'), isTrue);
      // Not overdue → no late-fee note.
      expect(message.contains('lewat'), isFalse);
      expect(message.contains('denda'), isFalse);
    });

    test('renter message mentions the late fee when overdue', () {
      final String message = WhatsAppLauncher.buildRenterMessage(
        buildRental(endDate: DateTime.now().subtract(const Duration(days: 2))),
      );

      expect(message.contains('sudah lewat 2 hari'), isTrue);
      expect(message.contains('Rp 70.000'), isTrue); // 2 hari × Rp 35.000
      expect(message.contains('dipotong dari deposit'), isTrue);
    });

    test('renter deep link targets the normalised renter number', () {
      final Uri? uri = WhatsAppLauncher.buildRenterUri(buildRental());

      expect(uri, isNotNull);
      expect(uri!.host, 'wa.me');
      expect(uri.path, '/6281234567890'); // 0812… → 62812…
      expect(uri.queryParameters['text']!.contains('Order #'), isTrue);
      expect(uri.toString().contains(' '), isFalse);
    });

    test('renter deep link is null when the phone number is unusable', () {
      expect(WhatsAppLauncher.buildRenterUri(buildRental(phone: '')), isNull);
      expect(WhatsAppLauncher.buildRenterUri(buildRental(phone: '—')), isNull);
      expect(WhatsAppLauncher.buildRenterUri(buildRental(phone: '12345')),
          isNull);
    });
  });
}
