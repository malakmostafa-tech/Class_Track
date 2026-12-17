import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/auth_user_model.dart';

/// Remote data source contract for authentication providers.
abstract interface class AuthRemoteDataSource {
  AuthUserModel? get currentUser;

  Future<AuthUserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<AuthUserModel> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> deleteCurrentUser();

  Future<void> signOut();
}

/// Firebase Authentication implementation of [AuthRemoteDataSource].
class FirebaseAuthRemoteDataSource implements AuthRemoteDataSource {
  final FirebaseAuth? _firebaseAuth;

  const FirebaseAuthRemoteDataSource([this._firebaseAuth]);

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;

  @override
  AuthUserModel? get currentUser {
    if (_firebaseAuth == null && Firebase.apps.isEmpty) {
      return null;
    }
    final user = _auth.currentUser;
    return user == null ? null : AuthUserModel.fromFirebaseUser(user);
  }

  @override
  Future<AuthUserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Authentication succeeded without a user record.',
      );
    }
    return AuthUserModel.fromFirebaseUser(user);
  }

  @override
  Future<AuthUserModel> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Account creation succeeded without a user record.',
      );
    }

    final trimmedName = displayName?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      await user.updateDisplayName(trimmedName);
      await user.reload();
      final refreshedUser = _auth.currentUser ?? user;
      return AuthUserModel.fromFirebaseUser(refreshedUser);
    }

    return AuthUserModel.fromFirebaseUser(user);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> deleteCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.delete();
    }
  }

  @override
  Future<void> signOut() {
    return _auth.signOut();
  }
}
