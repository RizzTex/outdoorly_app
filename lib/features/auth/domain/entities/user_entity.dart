/// Domain representation of an authenticated Outdoorly user.
class UserEntity {
  const UserEntity({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.activeRole = 'customer',
    this.createdAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final String activeRole;
  final DateTime? createdAt;

  bool get isVendor => activeRole == 'vendor';
  bool get isCustomer => activeRole != 'vendor';

  UserEntity copyWith({
    String? uid,
    String? displayName,
    String? email,
    String? photoUrl,
    bool clearPhotoUrl = false,
    String? activeRole,
    DateTime? createdAt,
  }) {
    return UserEntity(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      activeRole: activeRole ?? this.activeRole,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserEntity &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.email == email &&
        other.photoUrl == photoUrl &&
        other.activeRole == activeRole &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(uid, displayName, email, photoUrl, activeRole, createdAt);
}
