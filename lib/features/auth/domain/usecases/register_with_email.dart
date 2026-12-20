import '../../../../core/errors/auth_failure.dart';
import '../entities/auth_user.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';

/// Use case for creating a new user account with email, password, name, and role.
class RegisterWithEmail {
  final AuthRepository _repository;

  const RegisterWithEmail(this._repository);

  Future<AuthUser> call({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const AuthFailure(
        code: 'invalid-name',
        message: 'Full name is required.',
        field: AuthErrorField.general,
      );
    }

    final trimmedUniversity = university?.trim();
    final trimmedRoleId = roleId?.trim();

    return _repository.registerWithEmailAndPassword(
      email: email.trim(),
      password: password,
      name: trimmedName,
      role: role,
      university:
          trimmedUniversity != null && trimmedUniversity.isNotEmpty
              ? trimmedUniversity
              : null,
      roleId:
          trimmedRoleId != null && trimmedRoleId.isNotEmpty
              ? trimmedRoleId
              : null,
    );
  }
}
