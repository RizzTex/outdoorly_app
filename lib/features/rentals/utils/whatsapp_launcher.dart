import 'package:url_launcher/url_launcher.dart';

import '../../../app/config/app_config.dart';
import '../../../core/utils/app_formatters.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/rental_model.dart';

/// WhatsApp confirmation deep link (`https://wa.me/<number>?text=<encoded>`).
class WhatsAppLauncher {
  const WhatsAppLauncher._();

  /// Auto-generated confirmation message shown to the store admin.
  static String buildMessage(RentalModel rental) {
    final String start = AppFormatters.formatLongDate(rental.startDate);
    final String end = AppFormatters.formatLongDate(rental.endDate);
    final String total = CurrencyFormatter.formatRp(rental.totalPrice);

    return 'Halo Admin Outdoorly! Saya *${rental.renterName}*, '
        'ingin konfirmasi transaksi sewa:\n'
        '📌 *No. Order:* ${rental.id}\n'
        '⛺ *Barang:* ${rental.gearTitle}\n'
        '📅 *Periode:* $start s/d $end (${rental.durationDays} Hari)\n'
        '💰 *Total Bayar (QRIS):* $total\n'
        '\n'
        'Bukti bayar QRIS sudah saya lunasi via aplikasi. Terima kasih!';
  }

  static Uri buildUri(
    RentalModel rental, {
    String number = AppConfig.adminWhatsAppNumber,
    String? message,
  }) {
    // `Uri.https` encodes the `text` query parameter (spaces, emoji, newlines).
    return Uri.https('wa.me', '/$number', <String, String>{
      'text': message ?? buildMessage(rental),
    });
  }

  /// Returns `false` when WhatsApp cannot be opened (no app / no network).
  static Future<bool> sendToAdmin(RentalModel rental) async {
    try {
      return await launchUrl(
        buildUri(rental),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
