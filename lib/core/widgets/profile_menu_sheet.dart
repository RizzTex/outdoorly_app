import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/config/app_colors.dart';
import '../../app/config/app_config.dart';
import '../../app/config/app_theme.dart';
import '../providers/user_role_provider.dart';
import 'neumorphic_card.dart';
import 'primary_button.dart';
import 'sheet_shell.dart';

/// Opens the expansive profile sheet. Role changes apply immediately.
Future<void> showProfileMenuSheet(BuildContext context) {
  return showAppSheet<void>(context, const ProfileMenuSheet());
}

/// Avatar + account status + segmented role switcher + role explanations.
///
/// Flutter's `showModalBottomSheet` builds under the app `Navigator`, so the
/// sheet keeps reacting to [UserRoleProvider] while it stays open.
class ProfileMenuSheet extends StatelessWidget {
  const ProfileMenuSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final UserRoleProvider roles = context.watch<UserRoleProvider>();

    return SheetShell(
      title: 'Profil',
      subtitle: 'Kelola akun & mode aplikasi',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _IdentityCard(roleLabel: roles.roleLabel),
          const SizedBox(height: 18),
          const Text(
            'Mode aplikasi',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pindah mode kapan saja. Perubahan langsung terasa di semua tab.',
            style: TextStyle(fontSize: 11.5, height: 1.35, color: AppColors.mute),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _RoleOption(
                  icon: Icons.person_outline_rounded,
                  label: 'Pelanggan',
                  selected: roles.isCustomer,
                  onTap: () =>
                      roles.switchRole(UserRole.customer),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RoleOption(
                  icon: Icons.storefront_outlined,
                  label: 'Penyedia Sewaan',
                  selected: roles.isVendor,
                  onTap: () => roles.switchRole(UserRole.vendor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _RoleInfoTile(
            icon: Icons.qr_code_2,
            title: 'Customer Mode',
            body: 'Fokus sewa alat, tiket QR, dan melihat sewaan pribadi.',
            active: roles.isCustomer,
          ),
          const SizedBox(height: 10),
          _RoleInfoTile(
            icon: Icons.inventory_2_outlined,
            title: 'Vendor Mode',
            body: 'Akses kelola stok barang, terima pengembalian, dan pantau '
                'seluruh transaksi masuk.',
            active: roles.isVendor,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Selesai',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Gradient avatar + user name + live "Akun aktif" status + role chip.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.roleLabel});

  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return NeumorphicCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.emeraldGradient,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primaryTeal.withValues(alpha: 0.4),
                  offset: const Offset(0, 8),
                  blurRadius: 16,
                  spreadRadius: -6,
                ),
              ],
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  AppConfig.userName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.tealBright,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Akun aktif',
                      style: TextStyle(fontSize: 11.5, color: AppColors.mute),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(
            label: roleLabel,
            bgColor: AppColors.tintTeal,
            textColor: AppColors.tintTealText,
          ),
        ],
      ),
    );
  }
}

/// One half of the segmented role switcher.
class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? null : AppColors.surface,
          gradient: selected ? AppColors.emeraldGradient : null,
          borderRadius: BorderRadius.circular(18),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: selected ? Colors.white : AppColors.mute,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.25,
                color: selected ? Colors.white : AppColors.mute,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explains what a role unlocks; the active one is highlighted.
class _RoleInfoTile extends StatelessWidget {
  const _RoleInfoTile({
    required this.icon,
    required this.title,
    required this.body,
    required this.active,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: active ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: active ? AppColors.tintTeal : AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active
                ? AppColors.primaryTeal.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NeumorphicIconBadge(icon: icon, size: 34, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: AppColors.mute,
                    ),
                  ),
                ],
              ),
            ),
            if (active) ...<Widget>[
              const SizedBox(width: 8),
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppColors.primaryTeal,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
