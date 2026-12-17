import '../repositories/auth_repository.dart';

/// Use case for sending a password reset email.
class SendPasswordResetEmail {
  final AuthRepository _repository;

  const SendPasswordResetEmail(this._repository);

  Future<void> call({required String email}) {
    return _repository.sendPasswordResetEmail(email: email.trim());
  }
}
