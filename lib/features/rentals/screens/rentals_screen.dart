import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../app/config/app_theme.dart';
import '../../../core/providers/user_role_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../models/rental_model.dart';
import '../providers/rental_provider.dart';
import '../utils/late_fee_calculator.dart';
import '../utils/whatsapp_launcher.dart';
import '../widgets/qr_ticket_dialog.dart';
import '../widgets/rental_card.dart';
import '../widgets/return_condition_sheet.dart';

/// SEWAAN — active / finished rental list + return checklist entry point.
///
/// New rentals always start from the catalog card, so this screen has no
/// "+ Sewa" shortcut: the header is title + active/finished filters.
/// Copy follows the active [UserRoleProvider] role: customers see their own
/// rentals ("Sewaan Saya"), vendors see incoming transactions
/// ("Daftar Transaksi Masuk").
class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  bool _showActive = true;

  /// Return flow (customer) / hand-over inspection (vendor) — same sheet.
  Future<void> _openInspection(
    RentalModel rental, {
    required bool byVendor,
  }) async {
    final LateFeeResult? fee = await showReturnConditionSheet(
      context,
      rental,
      byVendor: byVendor,
    );
    if (!mounted || fee == null) return;

    final String deposit = CurrencyFormatter.formatRp(fee.depositRefund);
    final String message;
    if (byVendor) {
      message = fee.isLate
          ? 'Alat diterima · denda ${CurrencyFormatter.formatRp(fee.lateFee)}'
              ' · deposit kembali $deposit'
          : 'Alat diterima · stok +1 · deposit $deposit dikembalikan';
    } else {
      message = fee.isLate
          ? 'Alat dikembalikan · denda ${CurrencyFormatter.formatRp(fee.lateFee)}'
              ' · deposit kembali $deposit'
          : 'Alat dikembalikan · deposit $deposit dikembalikan';
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openTicket(RentalModel rental, {required bool byVendor}) =>
      showQrTicketDialog(context, rental, byVendor: byVendor);

  Future<void> _contact(RentalModel rental, {required bool byVendor}) async {
    final bool opened = byVendor
        ? await WhatsAppLauncher.sendToRenter(rental)
        : await WhatsAppLauncher.sendToAdmin(rental);
    if (opened || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          byVendor
              ? 'Nomor WhatsApp penyewa tidak valid'
              : 'Tidak bisa membuka WhatsApp di perangkat ini',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final RentalProvider rentals = context.watch<RentalProvider>();
    final bool isVendor = context.watch<UserRoleProvider>().isVendor;
    final List<RentalModel> shown =
        _showActive ? rentals.activeRentals : rentals.history;

    final String emptyMessage = !_showActive
        ? 'Belum ada sewa yang selesai.'
        : isVendor
            ? 'Belum ada transaksi masuk. Transaksi baru muncul setelah '
                'penyewa membayar lewat QRIS.'
            : 'Tidak ada alat yang sedang disewa. Tekan Sewa di Katalog '
                'untuk membuat order baru.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        Text(
          isVendor ? 'Daftar Transaksi Masuk' : 'Sewaan Saya',
          style: const TextStyle(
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
                  emptyMessage,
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
              child: RentalCard(
                rental: rental,
                onInspect: () => _openInspection(rental, byVendor: isVendor),
                onTicket: () => _openTicket(rental, byVendor: isVendor),
                onContact: () => _contact(rental, byVendor: isVendor),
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
