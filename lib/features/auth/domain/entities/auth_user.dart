import '../models/user_role.dart';

/// Pure domain entity representing an authenticated ClassTrack user.
class AuthUser {
  final String uid;
  final String? email;
  final String? displayName;
  final UserRole? role;

  const AuthUser({
    required this.uid,
    this.email,
    this.displayName,
    this.role,
  });

  /// Non-empty display name for UI greeting and class ownership headers.
  String get effectiveName {
    final trimmed = displayName?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    final trimmedEmail = email?.trim();
    if (trimmedEmail != null && trimmedEmail.isNotEmpty) return trimmedEmail;
    return 'User';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthUser &&
        other.uid == uid &&
        other.email == email &&
        other.displayName == displayName &&
        other.role == role;
  }

  @override
  int get hashCode => Object.hash(uid, email, displayName, role);
}
