import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../app/config/app_theme.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/rental_model.dart';
import '../providers/rental_provider.dart';
import '../utils/late_fee_calculator.dart';
import '../utils/whatsapp_launcher.dart';
import '../widgets/qr_ticket_dialog.dart';
import '../widgets/return_condition_sheet.dart';

/// SEWAAN — active / finished rental list + return checklist entry point.
///
/// New rentals always start from the catalog card, so this screen has no
/// "+ Sewa" shortcut: the header is title + active/finished filters.
class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  bool _showActive = true;

  Future<void> _openReturn(RentalModel rental) async {
    final LateFeeResult? fee = await showReturnConditionSheet(context, rental);
    if (!mounted || fee == null) return;

    final String message = fee.isLate
        ? 'Alat dikembalikan · denda ${CurrencyFormatter.formatRp(fee.lateFee)}'
            ' · deposit kembali ${CurrencyFormatter.formatRp(fee.depositRefund)}'
        : 'Alat dikembalikan · deposit '
            '${CurrencyFormatter.formatRp(fee.depositRefund)} dikembalikan';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openTicket(RentalModel rental) =>
      showQrTicketDialog(context, rental);

  Future<void> _sendWhatsApp(RentalModel rental) async {
    final bool opened = await WhatsAppLauncher.sendToAdmin(rental);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak bisa membuka WhatsApp di perangkat ini'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final RentalProvider rentals = context.watch<RentalProvider>();
    final List<RentalModel> shown =
        _showActive ? rentals.activeRentals : rentals.history;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        const Text(
          'Sewaan',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            _FilterChip(
              label: 'Aktif (${rentals.activeCount})',
              selected: _showActive,
              onTap: () => setState(() => _showActive = true),
            ),
            const SizedBox(width: 10),
            _FilterChip(
              label: 'Selesai (${rentals.finishedCount})',
              selected: !_showActive,
              onTap: () => setState(() => _showActive = false),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          NeumorphicCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              children: <Widget>[
                const NeumorphicIconBadge(
                  icon: Icons.backpack_outlined,
                  size: 44,
                  iconSize: 22,
                ),
                const SizedBox(height: 12),
                Text(
                  _showActive
                      ? 'Tidak ada alat yang sedang disewa. Tekan Sewa untuk membuat order baru.'
                      : 'Belum ada sewa yang selesai.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.mute),
                ),
              ],
            ),
          )
        else
          for (final RentalModel rental in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _RentalCard(
                rental: rental,
                onReturn: () => _openReturn(rental),
                onTicket: () => _openTicket(rental),
                onWhatsApp: () => _sendWhatsApp(rental),
              ),
            ),
      ],
    );
  }
}

/// Active / finished filter chip.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryTeal : AppColors.surface,
          borderRadius: BorderRadius.circular(99),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primaryTeal.withValues(alpha: 0.45),
                    offset: const Offset(0, 8),
                    blurRadius: 14,
                    spreadRadius: -6,
                  ),
                ]
              : AppTheme.smallShadow,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : AppColors.mute,
          ),
        ),
      ),
    );
  }
}

/// Rental transaction card with status badge, ticket/WA actions and photos.
class _RentalCard extends StatelessWidget {
  const _RentalCard({
    required this.rental,
    required this.onReturn,
    required this.onTicket,
    required this.onWhatsApp,
  });

  final RentalModel rental;
  final VoidCallback onReturn;
  final VoidCallback onTicket;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final RentalStatus status = DateHelpers.statusOf(
      storedStatus: rental.status,
      start: rental.startDate,
      end: rental.endDate,
    );
    final RentalStatusInfo info = DateHelpers.statusInfo(status);
    final bool isReturned = rental.isReturned;
    final File? before =
        FileStorageService.instance.fileIfExists(rental.conditionPhotoBefore);
    final File? after =
        FileStorageService.instance.fileIfExists(rental.conditionPhotoAfter);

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
                '${rental.durationDays} hari',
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
          if (before != null || after != null) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                if (before != null) _PhotoThumb(file: before, label: 'Sebelum'),
                if (before != null && after != null) const SizedBox(width: 12),
                if (after != null) _PhotoThumb(file: after, label: 'Sesudah'),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: 'Tiket QR',
                  icon: Icons.qr_code_2,
                  height: 40,
                  radius: 13,
                  onPressed: onTicket,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SecondaryButton(
                  label: 'WA admin',
                  icon: Icons.chat_outlined,
                  height: 40,
                  radius: 13,
                  onPressed: onWhatsApp,
                ),
              ),
            ],
          ),
          if (!isReturned) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: 'Kembalikan alat',
                height: 44,
                onPressed: onReturn,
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
  const _PhotoThumb({required this.file, required this.label});

  final File file;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(file, width: 64, height: 64, fit: BoxFit.cover),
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
