import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/providers/user_role_provider.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/gear_model.dart';

/// Gear card in the 2-column catalog grid, role aware.
///
/// * customer → primary CTA `+ Sewa` (emerald gradient) opens the rent sheet.
/// * vendor   → neumorphic `Edit` CTA opens the pre-filled
///   "Edit Alat Katalog" sheet (name, price, deposit, stock).
class GearCard extends StatelessWidget {
  const GearCard({
    super.key,
    required this.gear,
    required this.onRent,
    required this.onEdit,
  });

  final GearModel gear;

  /// Customer action — `showRentSheet(context, gearId: gear.id)`.
  final VoidCallback onRent;

  /// Vendor action — `showAddGearSheet(context, gearToEdit: gear)`.
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final bool isVendor = context.watch<UserRoleProvider>().isVendor;
    final File? image =
        FileStorageService.instance.fileIfExists(gear.imagePath);
    final bool available = gear.isAvailable && gear.stock > 0;

    return NeumorphicCard(
      radius: 22,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 84,
              width: double.infinity,
              color: AppColors.background,
              child: image != null
                  ? Image.file(image, fit: BoxFit.cover)
                  : Center(
                      child: Icon(
                        categoryIcon(gear.category),
                        size: 30,
                        color: AppColors.primaryTeal,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            gear.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              // `Flexible` keeps long prices (e.g. Rp 1.250.000) inside the
              // narrow grid cell instead of overflowing the row.
              Flexible(
                child: Text(
                  CurrencyFormatter.formatRp(gear.pricePerDay),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.tintTealText,
                  ),
                ),
              ),
              const Text(
                '/hari',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  color: AppColors.mute,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Deposit ${CurrencyFormatter.formatRp(gear.depositFee)}, '
            'stok ${gear.stock}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.mute),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: isVendor
                ? _EditButton(onPressed: onEdit)
                : PrimaryButtonSmall(
                    label: available ? '+ Sewa' : 'Stok Habis',
                    icon: available ? Icons.add : null,
                    disabled: !available,
                    onPressed: available ? onRent : null,
                  ),
          ),
        ],
      ),
    );
  }
}


/// Compact neumorphic "Edit" CTA with a teal accent (vendor mode).
///
/// Matches [PrimaryButtonSmall]'s metrics (34px height, radius 12) so the grid
/// rows keep the same height in both roles.
class _EditButton extends StatelessWidget {
  const _EditButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: NeumorphicSmall(
        radius: 12,
        padding: EdgeInsets.zero,
        onTap: onPressed,
        child: const Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.edit_outlined, size: 13, color: AppColors.primaryTeal),
              SizedBox(width: 5),
              Text(
                'Edit',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryTeal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Category → icon mapping from the blueprint (`catIcon`).
IconData categoryIcon(String category) {
  switch (category) {
    case 'Tenda':
      return Icons.cabin_outlined;
    case 'Carrier':
      return Icons.backpack_outlined;
    case 'Sleeping Bag':
      return Icons.nightlight_round;
    case 'Penerangan':
      return Icons.wb_sunny_outlined;
    case 'Masak':
      return Icons.local_fire_department_outlined;
    case 'Accessories':
      return Icons.explore_outlined;
    default:
      return Icons.inventory_2_outlined;
  }
}
