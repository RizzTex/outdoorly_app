import '../entities/user_entity.dart';

/// Contract for authentication & user profile persistence.
abstract class AuthRepository {
  /// Emits the signed-in user or `null` whenever auth state changes.
  Stream<UserEntity?> get authStateChanges;

  /// Synchronously returns the currently cached user if available.
  UserEntity? get currentUser;

  /// Signs in an existing user with [email] and [password].
  Future<UserEntity> signIn({
    required String email,
    required String password,
  });

  /// Registers a new user and creates their `users/{uid}` Firestore document
  /// with the chosen [activeRole] (`'customer'` or `'vendor'`).
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
    String activeRole = 'customer',
  });

  /// Sends a password reset email to [email].
  Future<void> sendPasswordResetEmail({required String email});

  /// Signs out the current user.
  Future<void> signOut();
}
