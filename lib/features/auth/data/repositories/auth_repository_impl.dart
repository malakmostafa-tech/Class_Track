import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/errors/auth_failure.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';

/// Concrete [AuthRepository] backed by [AuthRemoteDataSource].
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  const AuthRepositoryImpl(this._remoteDataSource);

  @override
  AuthUser? get currentUser => _remoteDataSource.currentUser;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _execute(
      () => _remoteDataSource.signInWithEmailAndPassword(
        email: email,
        password: password,
      ),
    );
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) {
    return _execute(
      () => _remoteDataSource.registerWithEmailAndPassword(
        email: email,
        password: password,
        displayName: displayName,
      ),
    );
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _execute(
      () => _remoteDataSource.sendPasswordResetEmail(email: email),
    );
  }

  @override
  Future<void> signOut() {
    return _execute(_remoteDataSource.signOut);
  }

  Future<T> _execute<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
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
