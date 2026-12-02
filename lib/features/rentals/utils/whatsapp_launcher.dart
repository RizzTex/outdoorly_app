import 'package:url_launcher/url_launcher.dart';

import '../../../app/config/app_config.dart';
import '../../../core/utils/app_formatters.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/phone_helper.dart';
import '../models/rental_model.dart';
import 'late_fee_calculator.dart';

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
        '⛺ *Barang:* ${rental.gearTitle} (${rental.quantity} unit)\n'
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

  /// Vendor → renter follow-up about the active transaction.
  ///
  /// Mentions the return deadline and, when already overdue, the late fee that
  /// will be deducted from the deposit.
  static String buildRenterMessage(RentalModel rental) {
    final String end = AppFormatters.formatLongDate(rental.endDate);
    final LateFeeResult fee = LateFeeCalculator.compute(
      endDate: rental.endDate,
      pricePerDay: rental.pricePerDay,
      depositFee: rental.depositFee,
    );

    final StringBuffer buffer = StringBuffer()
      ..write(
        'Halo kak *${rental.renterName}*, mengenai sewaan '
        '*${rental.gearTitle}* (Order #${rental.id}) ',
      )
      ..write('yang dijadwalkan kembali *$end*.');

    if (fee.isLate) {
      buffer
        ..write('\n\nCatatan: waktu sewa sudah lewat ${fee.overdueDays} hari, ')
        ..write('denda ${CurrencyFormatter.formatRp(fee.lateFee)} ')
        ..write(
          '(${CurrencyFormatter.formatRp(rental.pricePerDay)}/hari) '
          'dipotong dari deposit.',
        );
    }

    buffer.write(
      '\n\nKami akan memeriksa kondisi alat saat serah terima. '
      'Balas chat ini kalau ada kendala. Terima kasih! 🙏',
    );
    return buffer.toString();
  }

  /// `null` when [RentalModel.renterPhone] is empty / not a valid mobile
  /// number, so callers can show a snackbar instead of opening WhatsApp.
  static Uri? buildRenterUri(RentalModel rental, {String? message}) {
    final String? number = PhoneHelper.normalize(rental.renterPhone);
    if (number == null) return null;
    return Uri.https('wa.me', '/$number', <String, String>{
      'text': message ?? buildRenterMessage(rental),
    });
  }

  /// Returns `false` when the renter number is invalid or WhatsApp cannot be
  /// opened (no app / no network).
  static Future<bool> sendToRenter(RentalModel rental) async {
    final Uri? uri = buildRenterUri(rental);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
