import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/exceptions/auth_failure.dart';
import '../models/user_model.dart';

/// Wraps [FirebaseAuth] and [FirebaseFirestore] calls for authentication.
class FirebaseAuthDataSource {
  FirebaseAuthDataSource({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final Map<String, String> _pendingRegistrationRoles = <String, String>{};

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  Stream<UserModel?> get authStateChanges {
    return _auth.authStateChanges().asyncMap((User? user) async {
      if (user == null) return null;
      return await _loadOrFallbackUser(user);
    });
  }

  UserModel? get currentUser {
    final User? user = _auth.currentUser;
    if (user == null) return null;
    final String emailKey = (user.email ?? '').trim().toLowerCase();
    final String fallbackRole =
        _pendingRegistrationRoles[emailKey] ?? 'customer';
    return UserModel.fromFirebaseUser(user, activeRole: fallbackRole);
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          code: 'user-not-found',
          message: 'Akun tidak ditemukan setelah login.',
        );
      }
      return await _loadOrFallbackUser(user);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebaseAuthException(e);
    }
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String activeRole = 'customer',
  }) async {
    final String cleanName = name.trim();
    final String cleanEmail = email.trim();
    final String normalizedRole =
        activeRole == 'vendor' ? 'vendor' : 'customer';
    final String emailKey = cleanEmail.toLowerCase();
    _pendingRegistrationRoles[emailKey] = normalizedRole;

    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          code: 'unknown',
          message: 'Gagal membuat akun pengguna.',
        );
      }

      await user.updateDisplayName(cleanName);

      final UserModel model = UserModel(
        uid: user.uid,
        displayName: cleanName,
        email: cleanEmail,
        photoUrl: null,
        activeRole: normalizedRole,
      );

      await _usersCollection.doc(user.uid).set(
            model.toMap(useServerTimestamp: true),
          );

      return model;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebaseAuthException(e);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AuthFailure(
          code: 'permission-denied',
          message: 'Akses Firestore ditolak. Pastikan Firestore Database sudah '
              'dibuat dan firestore.rules sudah di-deploy.',
        );
      }
      if (e.code == 'unavailable') {
        throw const AuthFailure(
          code: 'unavailable',
          message: 'Layanan Firestore sedang tidak terjangkau. Periksa koneksi '
              'atau pastikan Firestore Database sudah dibuat.',
        );
      }
      throw AuthFailure(
        code: e.code,
        message: 'Gagal menyimpan profil ke Firestore (${e.code}).',
      );
    } finally {
      _pendingRegistrationRoles.remove(emailKey);
    }
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebaseAuthException(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebaseAuthException(e);
    }
  }

  Future<UserModel> _loadOrFallbackUser(User user) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _usersCollection.doc(user.uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
    } catch (_) {
      // Fall back to FirebaseAuth profile if Firestore is temporarily unreachable.
    }
    final String emailKey = (user.email ?? '').trim().toLowerCase();
    final String fallbackRole =
        _pendingRegistrationRoles[emailKey] ?? 'customer';
    return UserModel.fromFirebaseUser(user, activeRole: fallbackRole);
  }
}
