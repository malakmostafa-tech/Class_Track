import '../models/user_role.dart';

/// Client-side validation logic for authentication forms in ClassTrack.
///
/// Designed to be decoupled from UI controllers and easily testable.
abstract final class AuthValidators {
  static const int minPasswordLength = 8;

  /// Standard email regex conforming to common RFC 5322 academic patterns.
  static final RegExp _emailRegExp = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$",
  );

  /// Validates full name input.
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required.';
    }
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      return 'Please enter your complete full name.';
    }
    return null;
  }

  /// Validates email address.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required.';
    }
    final trimmed = value.trim();
    if (!_emailRegExp.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Validates password with length and numeric complexity checks.
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters.';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must include at least one number.';
    }
    return null;
  }

  /// Validates password confirmation against the primary password.
  static String? validateConfirmPassword(
    String? confirmValue,
    String passwordValue,
  ) {
    if (confirmValue == null || confirmValue.isEmpty) {
      return 'Please confirm your password.';
    }
    if (confirmValue != passwordValue) {
      return 'Passwords do not match.';
    }
    return null;
  }

  /// Validates role selection.
  static String? validateRole(UserRole? role) {
    if (role == null) {
      return 'Please select your role.';
    }
    return null;
  }

  /// Validates role-specific ID (Student ID or Teacher/Staff ID).
  static String? validateRoleId(String? value, UserRole role) {
    if (value == null || value.trim().isEmpty) {
      return switch (role) {
        UserRole.student => 'Student ID is required.',
        UserRole.teacher => 'Teacher / Staff ID is required.',
      };
    }
    final trimmed = value.trim();
    if (trimmed.length < 3) {
      return switch (role) {
        UserRole.student =>
          'Enter your complete student ID (e.g. STU-2026-8942).',
        UserRole.teacher => 'Enter your complete faculty ID (e.g. FAC-9041).',
      };
    }
    return null;
  }

  /// Validates university selection.
  static String? validateUniversity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select your university.';
    }
    return null;
  }

  /// Validates terms of service checkbox acceptance.
  static String? validateTermsAgreement(bool accepted) {
    if (!accepted) {
      return 'You must accept the Terms of Service and Privacy   Policy.';
    }
    return null;
  }
}
