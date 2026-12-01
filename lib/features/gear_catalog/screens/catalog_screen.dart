import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../app/config/app_theme.dart';
import '../../../core/providers/user_role_provider.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../rentals/widgets/rent_sheet.dart';
import '../models/gear_model.dart';
import '../providers/gear_provider.dart';
import '../widgets/add_gear_sheet.dart';

/// KATALOG — category chips + 2-column gear grid.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.onRentalSaved});

  final VoidCallback? onRentalSaved;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _category = 'Semua';

  Future<void> _openAddGear() async {
    final bool? saved = await showAddGearSheet(context);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alat ditambahkan')),
      );
    }
  }

  Future<void> _rent(GearModel gear) async {
    final bool? paid = await showRentSheet(context, gearId: gear.id);
    if (!mounted || paid != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pembayaran QRIS berhasil · stok -1')),
    );
    widget.onRentalSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final GearProvider gearProvider = context.watch<GearProvider>();
    final bool isVendor = context.watch<UserRoleProvider>().isVendor;
    final List<GearModel> gears = gearProvider.byCategory(_category);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Katalog alat',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (isVendor)
              NeumorphicSmall(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                onTap: _openAddGear,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.add, size: 15, color: AppColors.primaryTeal),
                    SizedBox(width: 4),
                    Text(
                      'Stok baru',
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
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (final String category in <String>[
                'Semua',
                ...GearModel.categories,
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _CategoryChip(
                    label: category,
                    selected: category == _category,
                    onTap: () => setState(() => _category = category),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (gears.isEmpty)
          NeumorphicCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              children: <Widget>[
                const NeumorphicIconBadge(
                  icon: Icons.cabin_outlined,
                  size: 44,
                  iconSize: 22,
                ),
                const SizedBox(height: 12),
                Text(
                  isVendor
                      ? 'Belum ada alat di kategori ini. Tambahkan stok untuk '
                          'mengisinya.'
                      : 'Belum ada alat di kategori ini. Coba kategori lain '
                          'atau kembali lagi nanti.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.mute),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: gears.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.70,
            ),
            itemBuilder: (BuildContext context, int index) {
              final GearModel gear = gears[index];
              return _GearCard(gear: gear, onRent: () => _rent(gear));
            },
          ),
      ],
    );
  }
}

/// Category filter chip (blueprint `.chip`).
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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

/// Gear card in the 2-column catalog grid.
class _GearCard extends StatelessWidget {
  const _GearCard({required this.gear, required this.onRent});

  final GearModel gear;
  final VoidCallback onRent;

  @override
  Widget build(BuildContext context) {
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
                        _categoryIcon(gear.category),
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
              Text(
                CurrencyFormatter.formatRp(gear.pricePerDay),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.tintTealText,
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
            child: PrimaryButtonSmall(
              label: available ? 'Sewa' : 'Stok Habis',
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

/// Category → icon mapping from the blueprint (`catIcon`).
IconData _categoryIcon(String category) {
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
