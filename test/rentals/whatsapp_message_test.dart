import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/app/config/app_config.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/utils/whatsapp_launcher.dart';

RentalModel buildRental() {
  final DateTime start = DateTime(2026, 12, 1);
  return RentalModel(
    id: 'OUT-20261201-8X9A',
    renterName: 'Rama',
    renterPhone: '6281234567890',
    gearId: 'gear_001',
    gearTitle: 'Tenda Dome Kapasitas 4 Orang',
    startDate: start,
    endDate: start.add(const Duration(days: 2)),
    durationDays: 2,
    pricePerDay: 35000,
    totalPrice: 120000,
    depositFee: 50000,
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
  });
}
