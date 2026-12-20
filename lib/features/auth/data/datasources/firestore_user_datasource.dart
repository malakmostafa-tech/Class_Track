import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/user_role.dart';
import '../models/auth_user_model.dart';

/// Remote data source contract for persisted user profiles and roles.
abstract interface class UserProfileRemoteDataSource {
  Future<void> saveUserProfile({
    required String uid,
    required String email,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  });

  Future<AuthUserModel?> getUserProfile(String uid);
}

/// Cloud Firestore implementation of [UserProfileRemoteDataSource].
class FirestoreUserRemoteDataSource implements UserProfileRemoteDataSource {
  static const String usersCollection = 'users';
  static const Duration _operationTimeout = Duration(seconds: 12);

  final FirebaseFirestore? _firestore;

  const FirestoreUserRemoteDataSource([this._firestore]);

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  @override
  Future<void> saveUserProfile({
    required String uid,
    required String email,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  }) {
    final trimmedUniversity = university?.trim();
    final trimmedRoleId = roleId?.trim();
    final payload = <String, dynamic>{
      'uid': uid,
      'email': email,
      'name': name,
      'role': role.value,
      'createdAt': FieldValue.serverTimestamp(),
      if (trimmedUniversity != null && trimmedUniversity.isNotEmpty)
        'university': trimmedUniversity,
      if (trimmedRoleId != null && trimmedRoleId.isNotEmpty)
        'roleId': trimmedRoleId,
    };

    return _db
        .collection(usersCollection)
        .doc(uid)
        .set(payload)
        .timeout(_operationTimeout);
  }

  @override
  Future<AuthUserModel?> getUserProfile(String uid) async {
    final snapshot = await _db
        .collection(usersCollection)
        .doc(uid)
        .get()
        .timeout(_operationTimeout);
    final data = snapshot.data();
    if (!snapshot.exists || data == null) {
      return null;
    }
    return AuthUserModel.fromFirestore(uid, data);
  }
}
