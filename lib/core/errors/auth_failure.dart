/// Identifies which form field an [AuthFailure] relates to, if any.
enum AuthErrorField {
  email,
  password,
  general,
}

/// Domain-level authentication error decoupled from Firebase implementation details.
class AuthFailure implements Exception {
  final String code;
  final String message;
  final AuthErrorField field;

  const AuthFailure({
    required this.code,
    required this.message,
    this.field = AuthErrorField.general,
  });

  @override
  String toString() => 'AuthFailure(code: $code, field: $field, message: $message)';
}
