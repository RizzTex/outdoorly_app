import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/user_entity.dart';

/// Firestore & FirebaseAuth serialization for [UserEntity].
class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.displayName,
    required super.email,
    super.photoUrl,
    super.activeRole = 'customer',
    super.createdAt,
  });

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      uid: entity.uid,
      displayName: entity.displayName,
      email: entity.email,
      photoUrl: entity.photoUrl,
      activeRole: entity.activeRole,
      createdAt: entity.createdAt,
    );
  }

  /// Builds a [UserModel] from a Firestore `users/{uid}` document.
  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final dynamic rawCreatedAt = data['createdAt'];

    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    }

    return UserModel(
      uid: doc.id,
      displayName: (data['displayName'] as String?)?.trim() ?? '',
      email: (data['email'] as String?)?.trim() ?? '',
      photoUrl: data['photoUrl'] as String?,
      activeRole: (data['activeRole'] as String?) ?? 'customer',
      createdAt: parsedCreatedAt,
    );
  }

  /// Fallback builder from a Firebase [User] when the Firestore doc is absent.
  factory UserModel.fromFirebaseUser(
    User user, {
    String activeRole = 'customer',
  }) {
    final String email = user.email ?? '';
    final String fallbackName =
        email.contains('@') ? email.split('@').first : 'Pengguna';

    return UserModel(
      uid: user.uid,
      displayName: (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : fallbackName,
      email: email,
      photoUrl: user.photoURL,
      activeRole: activeRole,
      createdAt: user.metadata.creationTime,
    );
  }

  /// Serializes the model for Firestore `users/{uid}` storage.
  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return <String, dynamic>{
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'activeRole': activeRole,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : (createdAt != null ? Timestamp.fromDate(createdAt!) : null),
    };
  }
}
