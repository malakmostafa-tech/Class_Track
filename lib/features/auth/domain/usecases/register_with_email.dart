import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

/// Use case for creating a new user account with email and password.
class RegisterWithEmail {
  final AuthRepository _repository;

  const RegisterWithEmail(this._repository);

  Future<AuthUser> call({
    required String email,
    required String password,
    String? displayName,
  }) {
    return _repository.registerWithEmailAndPassword(
      email: email.trim(),
      password: password,
      displayName: displayName?.trim(),
    );
  }
}
