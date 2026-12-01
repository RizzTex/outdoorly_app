import 'package:flutter/material.dart';

/// Which side of the marketplace the app is currently presenting.
enum UserRole { customer, vendor }

/// Owns the active UI role.
///
/// Switching the role only changes UI affordances (which actions are visible) —
/// every role reads the same Hive boxes, so no data is hidden or lost.
/// The role lives in memory and resets to [UserRole.customer] on restart.
class UserRoleProvider extends ChangeNotifier {
  UserRole _role = UserRole.customer;

  UserRole get role => _role;

  bool get isCustomer => _role == UserRole.customer;

  bool get isVendor => _role == UserRole.vendor;

  /// Human readable label shown inside the profile sheet.
  String get roleLabel => isVendor ? 'Penyedia Sewaan' : 'Pelanggan';

  /// One-line summary of what the active role unlocks.
  String get roleDescription => isVendor
      ? 'Kelola stok barang, terima pengembalian, dan pantau transaksi masuk.'
      : 'Fokus sewa alat, tiket QR, dan melihat sewaan pribadi.';

  void switchRole(UserRole newRole) {
    if (_role == newRole) return;
    _role = newRole;
    notifyListeners();
  }

  void toggle() =>
      switchRole(isVendor ? UserRole.customer : UserRole.vendor);
}
