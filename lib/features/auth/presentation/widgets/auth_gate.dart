import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/config/app_colors.dart';
import '../../../../core/providers/user_role_provider.dart';
import '../../../gear_catalog/providers/gear_provider.dart';
import '../../../reminders/providers/reminder_provider.dart';
import '../../../rentals/providers/rental_provider.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';
import '../screens/login_screen.dart';

/// Listens to [AuthProvider] (`authStateChanges`) and routes between
/// [LoginScreen] and the authenticated [authenticatedChild] shell.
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
  String? _lastSyncedUid;
  String? _lastSyncedRole;

  void _syncRoleIfNeeded(UserEntity user) {
    if (_lastSyncedUid == user.uid && _lastSyncedRole == user.activeRole) {
      return;
    }
    _lastSyncedUid = user.uid;
    _lastSyncedRole = user.activeRole;
    final UserRole targetRole =
        user.isVendor ? UserRole.vendor : UserRole.customer;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<UserRoleProvider>().switchRole(targetRole);
      _maybeRead<GearProvider>(context)?.syncSession(
        uid: user.uid,
        isVendor: user.isVendor,
      );
      _maybeRead<ReminderProvider>(context)?.syncSession(uid: user.uid);
      _maybeRead<RentalProvider>(context)?.syncSession(
        uid: user.uid,
        isVendor: user.isVendor,
      );
    });
  }

  void _resetRoleIfNeeded() {
    if (_lastSyncedUid == null) return;
    _lastSyncedUid = null;
    _lastSyncedRole = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<UserRoleProvider>().switchRole(UserRole.customer);
      _maybeRead<GearProvider>(context)?.syncSession(
        uid: null,
        isVendor: false,
      );
      _maybeRead<ReminderProvider>(context)?.syncSession(uid: null);
      _maybeRead<RentalProvider>(context)?.syncSession(
        uid: null,
        isVendor: false,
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

    final UserEntity? user = auth.user;
    if (user == null) {
      _resetRoleIfNeeded();
      return const LoginScreen();
    }

    _syncRoleIfNeeded(user);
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
