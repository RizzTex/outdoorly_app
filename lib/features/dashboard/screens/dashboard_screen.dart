import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/providers/user_role_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../gear_catalog/widgets/add_gear_sheet.dart';
import '../../reminders/providers/reminder_provider.dart';
import '../../reminders/widgets/add_reminder_sheet.dart';
import '../../rentals/models/rental_model.dart';
import '../../rentals/providers/rental_provider.dart';
import '../../rentals/widgets/rent_sheet.dart';

/// BERANDA — hero "next return", 3 metric tiles and quick actions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenCatalog});

  final VoidCallback onOpenCatalog;

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openRent(BuildContext context) async {
    final bool? paid = await showRentSheet(context);
    if (paid == true && context.mounted) {
      _toast(context, 'Pembayaran QRIS berhasil · stok diperbarui');
    }
  }

  Future<void> _openAddGear(BuildContext context) async {
    final bool? saved = await showAddGearSheet(context);
    if (saved == true && context.mounted) _toast(context, 'Alat ditambahkan');
  }

  Future<void> _openAddReminder(BuildContext context) async {
    final bool? saved = await showAddReminderSheet(context);
    if (saved == true && context.mounted) {
      _toast(context, 'Pengingat dijadwalkan');
    }
  }

  @override
  Widget build(BuildContext context) {
    final RentalProvider rentals = context.watch<RentalProvider>();
    final ReminderProvider reminders = context.watch<ReminderProvider>();
    final bool isVendor = context.watch<UserRoleProvider>().isVendor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        _HeroCard(
          rental: rentals.nextDue,
          progress: rentals.nextDueProgress,
          onBrowseCatalog: onOpenCatalog,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _MetricTile(
                icon: Icons.backpack_outlined,
                value: '${rentals.activeCount}',
                label: 'Sewa aktif',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricTile(
                icon: Icons.calendar_month_outlined,
                value: '${rentals.dueTodayCount}',
                label: 'Kembali hari ini',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricTile(
                icon: Icons.pie_chart_outline_rounded,
                value: CurrencyFormatter.formatCompactRp(rentals.totalSpent),
                label: 'Total biaya sewa',
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            'Aksi cepat',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _QuickAction(
                icon: Icons.cabin_outlined,
                label: 'Sewa alat',
                onTap: () => _openRent(context),
              ),
            ),
            if (isVendor) ...<Widget>[
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  icon: Icons.add,
                  label: 'Tambah stok alat',
                  onTap: () => _openAddGear(context),
                ),
              ),
            ],
            const SizedBox(width: 12),
            Expanded(
              child: _QuickAction(
                icon: Icons.notifications_none_rounded,
                label: 'Pengingat kembali',
                badge: reminders.activeCount,
                onTap: () => _openAddReminder(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Emerald hero card with the contour map feel + rental trail.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.rental,
    required this.progress,
    required this.onBrowseCatalog,
  });

  final RentalModel? rental;
  final double progress;
  final VoidCallback onBrowseCatalog;

  @override
  Widget build(BuildContext context) {
    final RentalModel? r = rental;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(32),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.tealDeep.withValues(alpha: 0.45),
            offset: const Offset(0, 18),
            blurRadius: 30,
            spreadRadius: -12,
          ),
        ],
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -60,
            top: -70,
            child: _ContourRing(size: 230, opacity: 0.10),
          ),
          Positioned(
            right: -20,
            top: -30,
            child: _ContourRing(size: 160, opacity: 0.08),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: r == null ? _emptyState() : _content(r),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Belum ada sewa aktif',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pilih alat di katalog untuk memulai sewa pertama.',
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: Color(0xE6FFFFFF),
          ),
        ),
        const SizedBox(height: 16),
        NeumorphicSmall(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          onTap: onBrowseCatalog,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.cabin_outlined,
                size: 15,
                color: AppColors.primaryTeal,
              ),
              SizedBox(width: 6),
              Text(
                'Lihat katalog',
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
    );
  }

  Widget _content(RentalModel r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Berikutnya kembali',
          style: TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
        ),
        const SizedBox(height: 4),
        Text(
          r.gearTitle,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -0.3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Disewa ${r.renterName}',
          style: const TextStyle(fontSize: 13, color: Color(0xD9FFFFFF)),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.accentAmber,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
            child: Text(
              DateHelpers.countdownLabel(r.endDate),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        _Trail(progress: progress),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              DateHelpers.formatShortDate(r.startDate),
              style: const TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
            ),
            Text(
              DateHelpers.formatShortDate(r.endDate),
              style: const TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Decorative contour ring (blueprint hero ::before).
class _ContourRing extends StatelessWidget {
  const _ContourRing({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity),
          width: 12,
        ),
      ),
    );
  }
}

/// Amber rental trail with a white waypoint dot.
class _Trail extends StatelessWidget {
  const _Trail({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final double pct = progress.clamp(0.0, 1.0);

    return SizedBox(
      height: 22,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: <Widget>[
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          FractionallySizedBox(
            widthFactor: pct == 0 ? 0.001 : pct,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.accentAmber,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          Align(
            alignment: Alignment(pct * 2 - 1, 0),
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accentAmber, width: 4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Metric tile (icon badge + big value + caption).
class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return NeumorphicCard(
      radius: 22,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          NeumorphicIconBadge(icon: icon, size: 38, iconSize: 20),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              height: 1.25,
              color: AppColors.mute,
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick action card (blueprint `.qb`).
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSmall(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.tintTeal,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: AppColors.primaryTeal),
              ),
              if (badge != null && badge! > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentAmber,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.25,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
