import '../entities/auth_user.dart';
import '../models/user_role.dart';

/// Contract for authentication operations across ClassTrack.
abstract interface class AuthRepository {
  /// Returns the currently signed-in user, or `null` if unauthenticated.
  AuthUser? get currentUser;

  /// Authenticates an existing user with email and password and loads their role.
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Creates a new user account with email, password, name, and role.
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  });

  /// Sends a password reset link to [email].
  Future<void> sendPasswordResetEmail({required String email});

  /// Signs out the current user.
  Future<void> signOut();
}
