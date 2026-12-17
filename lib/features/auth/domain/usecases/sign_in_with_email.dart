import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

/// Use case for signing in an existing user with email and password.
class SignInWithEmail {
  final AuthRepository _repository;

  const SignInWithEmail(this._repository);

  Future<AuthUser> call({
    required String email,
    required String password,
  }) {
    return _repository.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }
}
