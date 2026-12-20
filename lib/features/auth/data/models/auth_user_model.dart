import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import '../../domain/entities/auth_user.dart';
import '../../domain/models/user_role.dart';

/// Data transfer model mapping Firebase Auth and Cloud Firestore user records to [AuthUser].
class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.uid,
    super.email,
    super.displayName,
    super.role,
    super.university,
    super.roleId,
  });

  factory AuthUserModel.fromFirebaseUser(
    firebase_auth.User user, {
    UserRole? role,
    String? university,
    String? roleId,
  }) {
    return AuthUserModel(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      role: role,
      university: university,
      roleId: roleId,
    );
  }

  factory AuthUserModel.fromFirestore(String uid, Map<String, dynamic> data) {
    final rawUid = data['uid'];
    final rawEmail = data['email'];
    final rawName = data['name'];
    final rawRole = data['role'];
    final rawUniversity = data['university'];
    final rawRoleId = data['roleId'];

    return AuthUserModel(
      uid: rawUid is String && rawUid.trim().isNotEmpty ? rawUid : uid,
      email: rawEmail is String ? rawEmail : null,
      displayName: rawName is String ? rawName : null,
      role: rawRole is String ? UserRole.tryFromString(rawRole) : null,
      university: rawUniversity is String && rawUniversity.trim().isNotEmpty
          ? rawUniversity.trim()
          : null,
      roleId: rawRoleId is String && rawRoleId.trim().isNotEmpty
          ? rawRoleId.trim()
          : null,
    );
  }

  AuthUserModel copyWith({
    String? email,
    String? displayName,
    UserRole? role,
    String? university,
    String? roleId,
  }) {
    return AuthUserModel(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      university: university ?? this.university,
      roleId: roleId ?? this.roleId,
    );
  }
}
