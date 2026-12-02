import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:outdoorly_app/features/rentals/models/rental_model.dart';
import 'package:outdoorly_app/features/rentals/utils/qr_ticket_payload.dart';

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
    quantity: 2,
    status: RentalModel.statusActive,
  );
}

void main() {
  group('QrTicketPayload', () {
    test('encodes the ticket contract as JSON', () {
      final RentalModel rental = buildRental();
      final Map<String, dynamic> decoded =
          jsonDecode(QrTicketPayload.encode(rental)) as Map<String, dynamic>;

      expect(decoded['orderId'], 'OUT-20261201-8X9A');
      expect(decoded['renter'], 'Rama');
      expect(decoded['gear'], 'Tenda Dome Kapasitas 4 Orang');
      expect(decoded['quantity'], '2');
      expect(decoded['status'], 'active');
      expect(decoded.keys.length, 5);
    });

    test('toMap mirrors the encoded JSON', () {
      final RentalModel rental = buildRental();
      final Map<String, String> map = QrTicketPayload.toMap(rental);

      expect(map, <String, String>{
        'orderId': rental.id,
        'renter': rental.renterName,
        'gear': rental.gearTitle,
        'quantity': '${rental.quantity}',
        'status': rental.status,
      });
      expect(QrTicketPayload.encode(rental), jsonEncode(map));
    });
  });
}
