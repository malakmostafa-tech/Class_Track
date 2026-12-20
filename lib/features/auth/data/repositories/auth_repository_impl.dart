import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/errors/auth_failure.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/models/user_role.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';
import '../datasources/firestore_user_datasource.dart';

/// Concrete [AuthRepository] backed by [AuthRemoteDataSource] and [UserProfileRemoteDataSource].
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final UserProfileRemoteDataSource _userProfileDataSource;
  AuthUser? _authenticatedUser;

  AuthRepositoryImpl(
    this._remoteDataSource,
    this._userProfileDataSource,
  );

  @override
  AuthUser? get currentUser {
    final firebaseUser = _remoteDataSource.currentUser;
    if (firebaseUser == null) {
      _authenticatedUser = null;
      return null;
    }
    if (_authenticatedUser?.uid == firebaseUser.uid) {
      return _authenticatedUser;
    }
    return firebaseUser;
  }

  @override
  Future<AuthUser?> restoreCurrentUser() async {
    final firebaseUser = _remoteDataSource.currentUser;
    if (firebaseUser == null) {
      _authenticatedUser = null;
      return null;
    }
    if (_authenticatedUser?.uid == firebaseUser.uid &&
        _authenticatedUser?.role != null) {
      return _authenticatedUser;
    }

    final profile = await _userProfileDataSource.getUserProfile(
      firebaseUser.uid,
    );
    if (profile == null || profile.role == null) {
      await _cleanupAuthSession(deleteAccount: false);
      return null;
    }

    final resolvedUser = AuthUser(
      uid: firebaseUser.uid,
      email: profile.email ?? firebaseUser.email,
      displayName: profile.displayName ?? firebaseUser.displayName,
      role: profile.role,
      university: profile.university,
      roleId: profile.roleId,
    );
    _authenticatedUser = resolvedUser;
    return resolvedUser;
  }

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _execute(() async {
      final signedInUser = await _remoteDataSource.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final profile = await _getProfileOrCleanupSession(signedInUser.uid);
      final role = profile?.role;
      if (profile == null || role == null) {
        await _cleanupAuthSession(deleteAccount: false);
        throw const AuthFailure(
          code: 'invalid-role',
          message:
              'Your account role is missing or invalid. Please contact support.',
          field: AuthErrorField.general,
        );
      }

      final resolvedUser = AuthUser(
        uid: signedInUser.uid,
        email: profile.email ?? signedInUser.email,
        displayName: profile.displayName ?? signedInUser.displayName,
        role: role,
        university: profile.university,
        roleId: profile.roleId,
      );
      _authenticatedUser = resolvedUser;
      return resolvedUser;
    });
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  }) {
    return _execute(() async {
      final createdUser = await _remoteDataSource.registerWithEmailAndPassword(
        email: email,
        password: password,
        displayName: name,
      );

      final resolvedEmail = createdUser.email ?? email;
      final trimmedUniversity = university?.trim();
      final trimmedRoleId = roleId?.trim();
      final normalizedUniversity =
          trimmedUniversity != null && trimmedUniversity.isNotEmpty
              ? trimmedUniversity
              : null;
      final normalizedRoleId =
          trimmedRoleId != null && trimmedRoleId.isNotEmpty
              ? trimmedRoleId
              : null;
      try {
        await _userProfileDataSource.saveUserProfile(
          uid: createdUser.uid,
          email: resolvedEmail,
          name: name,
          role: role,
          university: normalizedUniversity,
          roleId: normalizedRoleId,
        );
      } catch (_) {
        // Prevent leaving an authenticated session without a Firestore role profile.
        await _cleanupAuthSession(deleteAccount: true);
        rethrow;
      }

      final resolvedUser = AuthUser(
        uid: createdUser.uid,
        email: resolvedEmail,
        displayName: name,
        role: role,
        university: normalizedUniversity,
        roleId: normalizedRoleId,
      );
      _authenticatedUser = resolvedUser;
      return resolvedUser;
    });
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _execute(
      () => _remoteDataSource.sendPasswordResetEmail(email: email),
    );
  }

  @override
  Future<void> signOut() {
    return _execute(() async {
      _authenticatedUser = null;
      await _remoteDataSource.signOut();
    });
  }

  Future<AuthUser?> _getProfileOrCleanupSession(String uid) async {
    try {
      return await _userProfileDataSource.getUserProfile(uid);
    } catch (_) {
      await _cleanupAuthSession(deleteAccount: false);
      rethrow;
    }
  }

  Future<void> _cleanupAuthSession({required bool deleteAccount}) async {
    _authenticatedUser = null;
    if (deleteAccount) {
      try {
        await _remoteDataSource.deleteCurrentUser();
      } catch (_) {
        // Best-effort cleanup; always sign out below.
      }
    }
    try {
      await _remoteDataSource.signOut();
    } catch (_) {
      // Ignore secondary sign-out errors while surfacing original failure.
    }
  }

  Future<T> _execute<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on TimeoutException {
      throw const AuthFailure(
        code: 'timeout',
        message:
            'Request timed out. Make sure Cloud Firestore is enabled and check your connection.',
        field: AuthErrorField.general,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } on FirebaseException catch (e) {
      throw _mapFirestoreException(e);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(
        code: 'unknown',
        message: 'An unexpected error occurred: $e',
        field: AuthErrorField.general,
      );
    }
  }

  AuthFailure _mapFirestoreException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const AuthFailure(
        code: 'permission-denied',
        message: 'Permission denied while accessing user profile data.',
        field: AuthErrorField.general,
      ),
      'unavailable' => const AuthFailure(
        code: 'unavailable',
        message: 'Database is temporarily unavailable. Please try again.',
        field: AuthErrorField.general,
      ),
      _ => AuthFailure(
        code: e.code,
        message: e.message ?? 'Failed to access user profile.',
        field: AuthErrorField.general,
      ),
    };
  }

  AuthFailure _mapFirebaseAuthException(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' => const AuthFailure(
        code: 'user-not-found',
        message: 'No user found for that email.',
        field: AuthErrorField.email,
      ),
      'wrong-password' => const AuthFailure(
        code: 'wrong-password',
        message: 'Wrong password provided for that user.',
        field: AuthErrorField.password,
      ),
      'invalid-credential' => const AuthFailure(
        code: 'invalid-credential',
        message: 'Invalid email or password.',
        field: AuthErrorField.password,
      ),
      'weak-password' => const AuthFailure(
        code: 'weak-password',
        message: 'The password provided is too weak.',
        field: AuthErrorField.password,
      ),
      'email-already-in-use' => const AuthFailure(
        code: 'email-already-in-use',
        message: 'The account already exists for that email.',
        field: AuthErrorField.email,
      ),
      'invalid-email' => const AuthFailure(
        code: 'invalid-email',
        message: 'Please enter a valid email address.',
        field: AuthErrorField.email,
      ),
      'user-disabled' => const AuthFailure(
        code: 'user-disabled',
        message: 'This account has been disabled.',
        field: AuthErrorField.general,
      ),
      'too-many-requests' => const AuthFailure(
        code: 'too-many-requests',
        message: 'Too many attempts. Please wait a moment and try again.',
        field: AuthErrorField.general,
      ),
      'network-request-failed' => const AuthFailure(
        code: 'network-request-failed',
        message: 'Network error. Check your internet connection and try again.',
        field: AuthErrorField.general,
      ),
      'operation-not-allowed' => const AuthFailure(
        code: 'operation-not-allowed',
        message: 'Email/password sign-in is not enabled for this project.',
        field: AuthErrorField.general,
      ),
      'configuration-not-found' => const AuthFailure(
        code: 'configuration-not-found',
        message:
            'Firebase Authentication is not configured. Enable Email/Password sign-in in Firebase Console.',
        field: AuthErrorField.general,
      ),
      'internal-error'
          when (e.message ?? '').contains('CONFIGURATION_NOT_FOUND') =>
        const AuthFailure(
          code: 'configuration-not-found',
          message:
              'Firebase Authentication is not configured. Enable Email/Password sign-in in Firebase Console.',
          field: AuthErrorField.general,
        ),
      _ => AuthFailure(
        code: e.code,
        message: e.message ?? 'Authentication failed. Please try again.',
        field: AuthErrorField.general,
      ),
    };
  }
}
