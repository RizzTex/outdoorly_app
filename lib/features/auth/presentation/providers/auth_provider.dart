import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/user_entity.dart';
import '../../domain/exceptions/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';

/// Manages authentication state and exposes login/register/reset/sign-out actions.
class AuthProvider extends ChangeNotifier {
  AuthProvider({this.repository}) {
    if (repository != null) {
      _user = repository!.currentUser;
      _subscription = repository!.authStateChanges.listen(
        (UserEntity? user) {
          _user = user;
          _isInitializing = false;
          notifyListeners();
        },
        onError: (Object error) {
          _isInitializing = false;
          _errorMessage = error.toString();
          notifyListeners();
        },
      );
    } else {
      _isInitializing = false;
    }
  }

  final AuthRepository? repository;
  StreamSubscription<UserEntity?>? _subscription;

  UserEntity? _user;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;

  UserEntity? get user => _user;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _user = await _requireRepository().signIn(
        email: email,
        password: password,
      );
    });
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String activeRole = 'customer',
  }) async {
    return _runAuthAction(() async {
      _user = await _requireRepository().register(
        name: name,
        email: email,
        password: password,
        activeRole: activeRole,
      );
    });
  }

  Future<bool> sendPasswordResetEmail({required String email}) async {
    return _runAuthAction(() async {
      await _requireRepository().sendPasswordResetEmail(email: email);
    });
  }

  Future<void> signOut() async {
    final AuthRepository? repo = repository;
    if (repo == null) {
      _user = null;
      notifyListeners();
      return;
    }
    await _runAuthAction(() async {
      await repo.signOut();
      _user = null;
    });
  }

  AuthRepository _requireRepository() {
    final AuthRepository? repo = repository;
    if (repo == null) {
      throw const AuthFailure(
        code: 'unavailable',
        message: 'Layanan Firebase belum aktif di perangkat ini.',
      );
    }
    return repo;
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthFailure catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _isLoading = false;
      _errorMessage = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
