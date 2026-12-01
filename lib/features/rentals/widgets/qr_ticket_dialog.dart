import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/rental_model.dart';
import '../utils/qr_ticket_payload.dart';

/// Shows the digital pickup ticket (QR + order summary) as a dialog.
Future<void> showQrTicketDialog(BuildContext context, RentalModel rental) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x990B2B2E),
    builder: (BuildContext context) => _QrTicketDialog(rental: rental),
  );
}

class _QrTicketDialog extends StatelessWidget {
  const _QrTicketDialog({required this.rental});

  final RentalModel rental;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.neumorphShadow.withValues(alpha: 0.35),
              offset: const Offset(0, 12),
              blurRadius: 26,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Tiket QR pengambilan',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                CircleIconButton(
                  icon: Icons.close,
                  size: 34,
                  iconSize: 15,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Tunjukkan QR ini ke admin saat ambil & kembali alat.',
                style: TextStyle(fontSize: 11.5, color: AppColors.mute),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: QrTicketPayload.encode(rental),
                version: QrVersions.auto,
                size: 200,
                padding: EdgeInsets.zero,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            _TicketRow(label: 'No. order', value: rental.id),
            const SizedBox(height: 6),
            _TicketRow(label: 'Penyewa', value: rental.renterName),
            const SizedBox(height: 6),
            _TicketRow(label: 'Barang', value: rental.gearTitle),
            const SizedBox(height: 6),
            _TicketRow(
              label: 'Periode',
              value: '${DateHelpers.formatShortDate(rental.startDate)} – '
                  '${DateHelpers.formatShortDate(rental.endDate)}',
            ),
            const SizedBox(height: 6),
            _TicketRow(
              label: 'Total',
              value: CurrencyFormatter.formatRp(rental.totalPrice),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Tutup tiket',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.mute),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
