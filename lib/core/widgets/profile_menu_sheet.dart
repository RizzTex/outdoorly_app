import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/config/app_colors.dart';
import '../../app/config/app_config.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../providers/user_role_provider.dart';
import 'neumorphic_card.dart';
import 'primary_button.dart';
import 'sheet_shell.dart';

/// Opens the profile sheet showing account info, fixed role, and sign-out.
Future<void> showProfileMenuSheet(BuildContext context) {
  return showAppSheet<void>(context, const ProfileMenuSheet());
}

/// Avatar + account status + fixed role summary + sign-out CTA.
class ProfileMenuSheet extends StatelessWidget {
  const ProfileMenuSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final UserRoleProvider roles = context.watch<UserRoleProvider>();
    final AuthProvider? auth = context.watch<AuthProvider?>();
    final UserEntity? user = auth?.user;
    final String displayName =
        (user != null && user.displayName.isNotEmpty)
            ? user.displayName
            : AppConfig.userName;
    final String? email =
        (user != null && user.email.isNotEmpty) ? user.email : null;

    return SheetShell(
      title: 'Profil',
      subtitle: 'Informasi akun & peran aktif',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _IdentityCard(
            displayName: displayName,
            email: email,
            roleLabel: roles.roleLabel,
          ),
          const SizedBox(height: 16),
          _RoleInfoTile(
            icon: roles.isVendor
                ? Icons.inventory_2_outlined
                : Icons.qr_code_2,
            title: roles.isVendor ? 'Vendor Mode' : 'Customer Mode',
            body: roles.roleDescription,
            active: true,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Selesai',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 10),
          _SignOutButton(
            isLoading: auth?.isLoading ?? false,
            onPressed: () async {
              Navigator.of(context).pop();
              await auth?.signOut();
            },
          ),
        ],
      ),
    );
  }
}

/// Gradient avatar + user name + live "Akun aktif" status + role chip.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.displayName,
    required this.email,
    required this.roleLabel,
  });

  final String displayName;
  final String? email;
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
                Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (email != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    email!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.mute,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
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

/// Explains what the user's account role unlocks.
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

/// Soft-tinted sign-out button in the profile sheet.
class _SignOutButton extends StatelessWidget {
  const _SignOutButton({
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Material(
        color: AppColors.tintRed,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isLoading ? null : onPressed,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.tintRedText,
                    ),
                  )
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AppColors.tintRedText,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Keluar',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.tintRedText,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
