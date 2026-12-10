import '../entities/auth_user.dart';

/// Contract for authentication operations across ClassTrack.
abstract interface class AuthRepository {
  /// Returns the currently signed-in user, or `null` if unauthenticated.
  AuthUser? get currentUser;

  /// Authenticates an existing user with email and password.
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Creates a new user account with email and password.
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });

  /// Sends a password reset link to [email].
  Future<void> sendPasswordResetEmail({required String email});

  /// Signs out the current user.
  Future<void> signOut();
}
