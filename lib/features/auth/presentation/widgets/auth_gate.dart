import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/config/app_colors.dart';
import '../../../../core/providers/user_role_provider.dart';
import '../../../gear_catalog/providers/gear_provider.dart';
import '../../../reminders/providers/reminder_provider.dart';
import '../../../rentals/providers/rental_provider.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';

/// Listens to [AuthProvider] (`authStateChanges`) and keeps role & Firestore
/// data providers synced for both guest browsing (`user == null`) and
/// authenticated users (`user != null`), without blocking app launch.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authenticatedChild,
  });

  final Widget authenticatedChild;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _hasSynced = false;
  String? _lastSyncedUid;
  String? _lastSyncedRole;

  void _syncSessionIfNeeded(UserEntity? user) {
    final String? uid = user?.uid;
    final String role = user?.activeRole ?? 'customer';
    if (_hasSynced && _lastSyncedUid == uid && _lastSyncedRole == role) {
      return;
    }

    _hasSynced = true;
    _lastSyncedUid = uid;
    _lastSyncedRole = role;

    final bool isVendor = user?.isVendor ?? false;
    final UserRole targetRole =
        isVendor ? UserRole.vendor : UserRole.customer;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<UserRoleProvider>().switchRole(targetRole);
      _maybeRead<GearProvider>(context)?.syncSession(
        uid: uid,
        isVendor: isVendor,
      );
      _maybeRead<ReminderProvider>(context)?.syncSession(uid: uid);
      _maybeRead<RentalProvider>(context)?.syncSession(
        uid: uid,
        isVendor: isVendor,
      );
    });
  }

  T? _maybeRead<T>(BuildContext context) {
    try {
      return context.read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();

    if (auth.isInitializing) {
      return const _AuthLoadingScreen();
    }

    _syncSessionIfNeeded(auth.user);
    return widget.authenticatedChild;
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: AppColors.emeraldGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.landscape_rounded,
                size: 32,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AppColors.primaryTeal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
