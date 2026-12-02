import 'dart:convert';

import '../models/rental_model.dart';

/// Payload encoded inside the digital pickup ticket (`qr_flutter`).
///
/// Kept as a pure helper so the JSON contract can be unit-tested without
/// rendering a QR widget.
class QrTicketPayload {
  const QrTicketPayload._();

  static Map<String, String> toMap(RentalModel rental) => <String, String>{
    'orderId': rental.id,
    'renter': rental.renterName,
    'gear': rental.gearTitle,
    'quantity': '${rental.quantity}',
    'status': rental.status,
  };

  static String encode(RentalModel rental) => jsonEncode(toMap(rental));
}
