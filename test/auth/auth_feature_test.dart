import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:outdoorly_app/core/providers/user_role_provider.dart';
import 'package:outdoorly_app/core/widgets/profile_menu_sheet.dart';
import 'package:outdoorly_app/features/auth/data/models/user_model.dart';
import 'package:outdoorly_app/features/auth/domain/entities/user_entity.dart';
import 'package:outdoorly_app/features/auth/domain/exceptions/auth_failure.dart';
import 'package:outdoorly_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:outdoorly_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:outdoorly_app/features/auth/presentation/screens/register_screen.dart';
import 'package:outdoorly_app/features/auth/presentation/widgets/auth_gate.dart';

class _FakeAuthRepository implements AuthRepository {
  final StreamController<UserEntity?> _controller =
      StreamController<UserEntity?>.broadcast();
  UserEntity? _current;
  String? lastRegisteredRole;

  @override
  Stream<UserEntity?> get authStateChanges => _controller.stream;

  @override
  UserEntity? get currentUser => _current;

  void emitUser(UserEntity? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  Future<UserEntity> signIn({
    required String email,
    required String password,
  }) async {
    if (password == 'wrong') {
      throw AuthFailure.fromFirebaseAuthException(
        FirebaseAuthException(code: 'wrong-password'),
      );
    }
    final UserEntity user = UserEntity(
      uid: 'uid-1',
      displayName: 'Rama',
      email: email,
      activeRole: 'customer',
    );
    emitUser(user);
    return user;
  }

  @override
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
    String activeRole = 'customer',
  }) async {
    lastRegisteredRole = activeRole;
    final UserEntity user = UserEntity(
      uid: 'uid-2',
      displayName: name,
      email: email,
      photoUrl: null,
      activeRole: activeRole,
    );
    emitUser(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {
    emitUser(null);
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  group('AuthFailure Indonesian mapping', () {
    test('translates common FirebaseAuthException codes', () {
      expect(
        AuthFailure.mapFirebaseAuthCode('email-already-in-use'),
        contains('Email sudah dipakai'),
      );
      expect(
        AuthFailure.mapFirebaseAuthCode('wrong-password'),
        contains('Password'),
      );
      expect(
        AuthFailure.mapFirebaseAuthCode('network-request-failed'),
        contains('Jaringan bermasalah'),
      );
      expect(
        AuthFailure.mapFirebaseAuthCode('user-not-found'),
        contains('tidak ditemukan'),
      );
      expect(
        AuthFailure.mapFirebaseAuthCode('weak-password'),
        contains('terlalu lemah'),
      );
    });
  });

  group('UserModel', () {
    test('toMap includes required user fields and serverTimestamp option', () {
      const UserModel model = UserModel(
        uid: 'u1',
        displayName: 'Rama',
        email: 'rama@example.com',
        photoUrl: null,
        activeRole: 'customer',
      );

      final Map<String, dynamic> map = model.toMap(useServerTimestamp: true);
      expect(map['displayName'], 'Rama');
      expect(map['email'], 'rama@example.com');
      expect(map['photoUrl'], isNull);
      expect(map['activeRole'], 'customer');
      expect(map['createdAt'], isA<FieldValue>());
    });
  });

  group('AuthGate & Profile sign-out', () {
    testWidgets('routes between LoginScreen and main shell on authStateChanges',
        (WidgetTester tester) async {
      final _FakeAuthRepository repo = _FakeAuthRepository();
      final AuthProvider authProvider = AuthProvider(repository: repo);
      final UserRoleProvider roleProvider = UserRoleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<UserRoleProvider>.value(value: roleProvider),
          ],
          child: const MaterialApp(
            home: AuthGate(
              authenticatedChild: Scaffold(body: Text('Main Shell')),
            ),
          ),
        ),
      );

      repo.emitUser(null);
      await tester.pumpAndSettle();

      expect(find.text('Selamat datang kembali'), findsOneWidget);
      expect(find.text('Main Shell'), findsNothing);

      repo.emitUser(
        const UserEntity(
          uid: 'u1',
          displayName: 'Rama',
          email: 'rama@example.com',
          activeRole: 'customer',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Main Shell'), findsOneWidget);
      expect(find.text('Selamat datang kembali'), findsNothing);

      await authProvider.signOut();
      await tester.pumpAndSettle();

      expect(find.text('Selamat datang kembali'), findsOneWidget);
      repo.dispose();
    });

    testWidgets('ProfileMenuSheet shows user info and Keluar signs out',
        (WidgetTester tester) async {
      final _FakeAuthRepository repo = _FakeAuthRepository();
      final AuthProvider authProvider = AuthProvider(repository: repo);
      final UserRoleProvider roleProvider = UserRoleProvider();

      repo.emitUser(
        const UserEntity(
          uid: 'u1',
          displayName: 'Budi Santoso',
          email: 'budi@example.com',
          activeRole: 'customer',
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<UserRoleProvider>.value(value: roleProvider),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ProfileMenuSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('budi@example.com'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);

      await tester.ensureVisible(find.text('Keluar'));
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(authProvider.isAuthenticated, isFalse);
      repo.dispose();
    });

    testWidgets('RegisterScreen allows selecting Vendor or Penyewa role',
        (WidgetTester tester) async {
      final _FakeAuthRepository repo = _FakeAuthRepository();
      final AuthProvider authProvider = AuthProvider(repository: repo);
      final UserRoleProvider roleProvider = UserRoleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<UserRoleProvider>.value(value: roleProvider),
          ],
          child: const MaterialApp(home: RegisterScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daftar sebagai'), findsOneWidget);
      expect(find.text('Penyewa'), findsOneWidget);
      expect(find.text('Vendor'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Rama Pratama'),
        'Rama Vendor',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'nama@email.com'),
        'vendor@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Minimal 6 karakter'),
        'password123',
      );

      await tester.ensureVisible(find.text('Vendor'));
      await tester.tap(find.text('Vendor'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(repo.lastRegisteredRole, 'vendor');
      expect(authProvider.user?.activeRole, 'vendor');
      repo.dispose();
    });

    testWidgets(
        'AuthGate updates UserRoleProvider if activeRole changes for same uid',
        (WidgetTester tester) async {
      final _FakeAuthRepository repo = _FakeAuthRepository();
      final AuthProvider authProvider = AuthProvider(repository: repo);
      final UserRoleProvider roleProvider = UserRoleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<UserRoleProvider>.value(value: roleProvider),
          ],
          child: const MaterialApp(
            home: AuthGate(
              authenticatedChild: Scaffold(body: Text('Main Shell')),
            ),
          ),
        ),
      );

      // Simulate authStateChanges emitting fallback customer first, then vendor.
      repo.emitUser(
        const UserEntity(
          uid: 'u-race',
          displayName: 'Vendor User',
          email: 'vendor@example.com',
          activeRole: 'customer',
        ),
      );
      await tester.pumpAndSettle();
      expect(roleProvider.isCustomer, isTrue);

      repo.emitUser(
        const UserEntity(
          uid: 'u-race',
          displayName: 'Vendor User',
          email: 'vendor@example.com',
          activeRole: 'vendor',
        ),
      );
      await tester.pumpAndSettle();
      expect(roleProvider.isVendor, isTrue);

      repo.dispose();
    });
  });
}
