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
import '../widgets/rent_sheet.dart';
import '../widgets/return_condition_sheet.dart';

/// SEWAAN — active / finished rental list + return checklist entry point.
class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key, this.onRentalSaved});

  final VoidCallback? onRentalSaved;

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  bool _showActive = true;

  Future<void> _openRent() async {
    final bool? saved = await showRentSheet(context);
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sewa disimpan')),
    );
    setState(() => _showActive = true);
    widget.onRentalSaved?.call();
  }

  Future<void> _openReturn(RentalModel rental) async {
    final bool? done = await showReturnConditionSheet(context, rental);
    if (!mounted || done != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alat dikembalikan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final RentalProvider rentals = context.watch<RentalProvider>();
    final List<RentalModel> shown =
        _showActive ? rentals.activeRentals : rentals.history;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Sewaan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.ink,
                ),
              ),
            ),
            NeumorphicSmall(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              onTap: _openRent,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.add, size: 15, color: AppColors.primaryTeal),
                  SizedBox(width: 4),
                  Text(
                    'Sewa',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryTeal,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
                      ? 'Tidak ada alat yang sedang disewa. Tekan Sewa untuk mencatat transaksi baru.'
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

/// Rental transaction card with status badge and condition photos.
class _RentalCard extends StatelessWidget {
  const _RentalCard({required this.rental, required this.onReturn});

  final RentalModel rental;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final RentalStatus status = DateHelpers.statusOf(
      storedStatus: rental.status,
      start: rental.startDate,
      end: rental.endDate,
    );
    final RentalStatusInfo info = DateHelpers.statusInfo(status);
    final bool isReturned = rental.status == RentalModel.statusReturned;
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
                    const SizedBox(height: 2),
                    Text(
                      '${rental.renterName}, '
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
                'Deposit ${CurrencyFormatter.formatRp(rental.deposit)}',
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
          if (!isReturned) ...<Widget>[
            const SizedBox(height: 12),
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
