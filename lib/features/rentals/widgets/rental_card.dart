import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/providers/user_role_provider.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/phone_helper.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/stored_image.dart';
import '../models/rental_model.dart';

/// Rental transaction card, role aware.
///
/// * customer → own rental: "Kembalikan alat", "Tiket QR", "WA Admin"
/// * vendor   → incoming transaction: "Terima & Periksa Alat",
///   "Cek Tiket QR", "WA Penyewa"
class RentalCard extends StatelessWidget {
  const RentalCard({
    super.key,
    required this.rental,
    required this.onInspect,
    required this.onTicket,
    required this.onContact,
  });

  final RentalModel rental;

  /// Return / vendor inspection flow (checklist + photo + late-fee settle).
  final VoidCallback onInspect;

  /// QR ticket dialog (customer shows it, vendor verifies it).
  final VoidCallback onTicket;

  /// WhatsApp to the admin (customer) or to the renter (vendor).
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final bool isVendor = context.watch<UserRoleProvider>().isVendor;
    final RentalStatus status = DateHelpers.statusOf(
      storedStatus: rental.status,
      start: rental.startDate,
      end: rental.endDate,
    );
    final RentalStatusInfo info = DateHelpers.statusInfo(status);
    final bool isReturned = rental.isReturned;
    final bool hasBefore =
        FileStorageService.instance.hasImage(rental.conditionPhotoBefore);
    final bool hasAfter =
        FileStorageService.instance.hasImage(rental.conditionPhotoAfter);

    return NeumorphicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      rental.gearTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${rental.id} · ${rental.renterName}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mute,
                      ),
                    ),
                    if (isVendor && rental.renterPhone.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        'WA: ${PhoneHelper.toDisplay(rental.renterPhone)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.mute,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      '${DateHelpers.formatShortDate(rental.startDate)} sampai '
                      '${DateHelpers.formatShortDate(rental.endDate)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mute,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: info.label,
                bgColor: info.background,
                textColor: info.foreground,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                rental.quantity > 1
                    ? '${rental.quantity} unit · ${rental.durationDays} hari'
                    : '${rental.durationDays} hari',
                style: const TextStyle(fontSize: 11.5, color: AppColors.mute),
              ),
              const Spacer(),
              Text(
                'Deposit ${CurrencyFormatter.formatRp(rental.depositFee)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.mute),
              ),
              const SizedBox(width: 10),
              Text(
                CurrencyFormatter.formatRp(rental.totalPrice),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          if (rental.discountAmount > 0) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Hemat 10% · ${CurrencyFormatter.formatRp(rental.discountAmount)}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.tintTealText,
              ),
            ),
          ],
          if (isReturned && rental.lateFee > 0) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Denda terlambat ${CurrencyFormatter.formatRp(rental.lateFee)} · '
              'deposit kembali ${CurrencyFormatter.formatRp(rental.depositRefund)}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.tintRedText,
              ),
            ),
          ],
          if (hasBefore || hasAfter) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                if (hasBefore)
                  _PhotoThumb(
                    source: rental.conditionPhotoBefore!,
                    label: 'Sebelum',
                  ),
                if (hasBefore && hasAfter) const SizedBox(width: 12),
                if (hasAfter)
                  _PhotoThumb(
                    source: rental.conditionPhotoAfter!,
                    label: 'Sesudah',
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: isVendor ? 'Cek Tiket QR' : 'Tiket QR',
                  icon: isVendor ? Icons.qr_code_scanner : Icons.qr_code_2,
                  height: 40,
                  radius: 13,
                  onPressed: onTicket,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SecondaryButton(
                  label: isVendor ? 'WA Penyewa' : 'WA Admin',
                  icon: isVendor ? Icons.chat : Icons.chat_outlined,
                  height: 40,
                  radius: 13,
                  onPressed: onContact,
                ),
              ),
            ],
          ),
          if (!isReturned) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: isVendor ? 'Terima & Periksa Alat' : 'Kembalikan alat',
                icon: isVendor
                    ? Icons.fact_check_outlined
                    : Icons.assignment_return_outlined,
                height: 44,
                onPressed: onInspect,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 64×64 condition photo with caption.
class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.source, required this.label});

  final String source;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: StoredImage(
            source: source,
            width: 64,
            height: 64,
            fallback: Container(
              width: 64,
              height: 64,
              color: AppColors.background,
              child: const Icon(
                Icons.broken_image_outlined,
                size: 20,
                color: AppColors.mute,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.mute),
        ),
      ],
    );
  }
}
