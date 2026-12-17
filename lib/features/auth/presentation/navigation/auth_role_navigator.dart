import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/models/user_role.dart';

/// Handles post-authentication role-based routing into Classes pages.
abstract final class AuthRoleNavigator {
  /// Returns the destination route for [role], or `null` if [role] is missing.
  static String? routeForRole(UserRole? role) {
    return switch (role) {
      UserRole.teacher => AppRoutes.teacherClasses,
      UserRole.student => AppRoutes.studentClasses,
      null => null,
    };
  }

  /// Navigates to the user's role-specific Classes page and clears auth history.
  ///
  /// Returns `false` without navigating if [user.role] is missing.
  static bool navigateToClassesForUser(BuildContext context, AuthUser user) {
    final route = routeForRole(user.role);
    if (route == null) return false;

    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(route, (_) => false, arguments: user);
    return true;
  }
}
