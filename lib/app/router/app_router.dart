import 'package:flutter/material.dart';

import '../../features/attendance/attendance.dart';
import '../../features/auth/auth.dart';
import '../../features/classes/classes.dart';
import '../../features/dashboard/dashboard.dart';
import '../../features/intro/intro.dart';
import '../../features/profile/profile.dart';
import '../di/app_dependencies.dart';
import 'app_routes.dart';

/// Central route generator for the ClassTrack application.
///
/// Configures [onGenerateRoute] to map [RouteSettings.name] strings
/// to their corresponding screen widgets with appropriate transitions.
final class AppRouter {
  const AppRouter._();

  /// Main route generator passed to [MaterialApp.onGenerateRoute].
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return generateRoute(settings);
  }

  /// Route generator with optional [signedInUser] override for testing role guards.
  static Route<dynamic> generateRoute(
    RouteSettings settings, {
    AuthUser? signedInUser,
  }) {
    // Arguments passed during navigation via Navigator.pushNamed(context, route, arguments: ...)
    final Object? arguments = settings.arguments;
    AuthUser? resolveSignedInUser() =>
        signedInUser ?? AppDependencies.authRepository.currentUser;

    switch (settings.name) {
      // ==========================================
      // Initial / Splash / Intro
      // ==========================================
      case AppRoutes.initial:
      case AppRoutes.splash:
        return _buildRoute(const SplashPage(), settings: settings);

      case AppRoutes.intro:
        return _buildFadeRoute(const IntroPage(), settings: settings);

      // ==========================================
      // Auth Feature
      // ==========================================
      case AppRoutes.login:
        return _buildRoute(const SignInPage(), settings: settings);

      case AppRoutes.register:
        return _buildRoute(const RegisterPage(), settings: settings);

      case AppRoutes.forgotPassword:
      case AppRoutes.resetPassword:
        final initialEmail = arguments is String ? arguments : null;
        return _buildRoute(
          ResetPasswordPage(initialEmail: initialEmail),
          settings: settings,
        );

      case AppRoutes.otpVerification:
        return _buildRoute(
          _PlaceholderPage(
            title: 'OTP Verification',
            routeName: AppRoutes.otpVerification,
            featurePath:
                'lib/features/auth/presentation/pages/otp_verification_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      // ==========================================
      // Dashboard Feature
      // ==========================================
      case AppRoutes.dashboard:
        final activeUser = resolveSignedInUser();
        final candidate = arguments is AuthUser ? arguments : activeUser;
        if (candidate?.role == UserRole.student) {
          return _buildRoute(
            StudentDashboardPage(
              studentId: candidate!.uid,
              studentName: candidate.effectiveName,
            ),
            settings: settings,
          );
        }
        return _buildProtectedClassesRoute(
          settings: settings,
          expectedRole: UserRole.teacher,
          arguments: arguments,
          signedInUser: activeUser,
          builder: (user) => TeacherDashboardPage(
            teacherId: user.uid,
            teacherName: user.effectiveName,
          ),
        );

      // ==========================================
      // Classes Feature
      // ==========================================
      case AppRoutes.classes:
        final activeUser = resolveSignedInUser();
        final candidate = arguments is AuthUser ? arguments : activeUser;
        if (candidate?.role == UserRole.teacher) {
          return _buildProtectedClassesRoute(
            settings: settings,
            expectedRole: UserRole.teacher,
            arguments: candidate,
            signedInUser: activeUser,
            builder: (user) => TeacherClassesPage(
              teacherId: user.uid,
              teacherName: user.effectiveName,
            ),
          );
        }
        if (candidate?.role == UserRole.student) {
          return _buildProtectedClassesRoute(
            settings: settings,
            expectedRole: UserRole.student,
            arguments: candidate,
            signedInUser: activeUser,
            builder: (user) => StudentClassesPage(
              studentId: user.uid,
              studentName: user.effectiveName,
            ),
          );
        }
        return _unauthorizedRoleRoute(settings);

      case AppRoutes.teacherClasses:
        return _buildProtectedClassesRoute(
          settings: settings,
          expectedRole: UserRole.teacher,
          arguments: arguments,
          signedInUser: resolveSignedInUser(),
          builder: (user) => TeacherClassesPage(
            teacherId: user.uid,
            teacherName: user.effectiveName,
          ),
        );

      case AppRoutes.studentClasses:
        return _buildProtectedClassesRoute(
          settings: settings,
          expectedRole: UserRole.student,
          arguments: arguments,
          signedInUser: resolveSignedInUser(),
          builder: (user) => StudentClassesPage(
            studentId: user.uid,
            studentName: user.effectiveName,
          ),
        );

      case AppRoutes.classDetails:
        if (arguments is ClassEntity) {
          return _buildRoute(
            ClassDetailsPage(classEntity: arguments),
            settings: settings,
          );
        }
        return _errorRoute(settings);

      case AppRoutes.createClass:
        return _buildRoute(
          const _PlaceholderPage(
            title: 'Create Class',
            routeName: AppRoutes.createClass,
            featurePath:
                'lib/features/classes/presentation/pages/create_class_page.dart',
          ),
          settings: settings,
        );

      case AppRoutes.editClass:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Edit Class',
            routeName: AppRoutes.editClass,
            featurePath:
                'lib/features/classes/presentation/pages/edit_class_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      // ==========================================
      // Attendance Feature
      // ==========================================
      case AppRoutes.attendance:
        final activeUser = resolveSignedInUser();
        final candidate = arguments is AuthUser ? arguments : activeUser;
        return _buildRoute(
          StudentAttendancePage(
            studentId: candidate?.uid ?? 'std_01',
            studentName: candidate?.effectiveName ?? 'Alex Rivera',
          ),
          settings: settings,
        );

      case AppRoutes.takeAttendance:
      case AppRoutes.startSession:
        if (arguments is ClassEntity) {
          final activeUser = resolveSignedInUser();
          if (activeUser != null && activeUser.role != UserRole.teacher) {
            return _unauthorizedRoleRoute(
              settings,
              expectedRole: UserRole.teacher,
            );
          }
          return _buildRoute(
            StartSessionPage(
              teacherId: arguments.teacherId,
              teacherName: arguments.teacherName,
              initialClass: arguments,
            ),
            settings: settings,
          );
        }
        return _buildProtectedClassesRoute(
          settings: settings,
          expectedRole: UserRole.teacher,
          arguments: arguments,
          signedInUser: resolveSignedInUser(),
          builder: (user) => StartSessionPage(
            teacherId: user.uid,
            teacherName: user.effectiveName,
          ),
        );

      case AppRoutes.attendanceScanner:
        return _buildRoute(
          const _PlaceholderPage(
            title: 'QR Attendance Scanner',
            routeName: AppRoutes.attendanceScanner,
            featurePath:
                'lib/features/attendance/presentation/pages/attendance_scanner_page.dart',
          ),
          settings: settings,
        );

      case AppRoutes.attendanceDetails:
      case AppRoutes.liveSession:
        final activeUser = resolveSignedInUser();
        if (activeUser != null && activeUser.role != UserRole.teacher) {
          return _unauthorizedRoleRoute(
            settings,
            expectedRole: UserRole.teacher,
          );
        }
        if (arguments is AttendanceSession) {
          return _buildRoute(
            LiveSessionPage(
              sessionId: arguments.id,
              initialSession: arguments,
              teacherId: arguments.teacherId,
              teacherName: arguments.teacherName,
            ),
            settings: settings,
          );
        }
        if (arguments is ClassEntity) {
          return _buildRoute(
            LiveSessionPage(
              teacherId: arguments.teacherId,
              teacherName: arguments.teacherName,
            ),
            settings: settings,
          );
        }
        return _buildProtectedClassesRoute(
          settings: settings,
          expectedRole: UserRole.teacher,
          arguments: arguments,
          signedInUser: activeUser,
          builder: (user) => LiveSessionPage(
            teacherId: user.uid,
            teacherName: user.effectiveName,
          ),
        );

      // ==========================================
      // Quiz Feature
      // ==========================================
      case AppRoutes.quizzes:
        return _buildRoute(
          const _PlaceholderPage(
            title: 'Quizzes',
            routeName: AppRoutes.quizzes,
            featurePath:
                'lib/features/quiz/presentation/pages/quizzes_page.dart',
          ),
          settings: settings,
        );

      case AppRoutes.quizDetails:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Quiz Details',
            routeName: AppRoutes.quizDetails,
            featurePath:
                'lib/features/quiz/presentation/pages/quiz_details_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      case AppRoutes.takeQuiz:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Take Quiz',
            routeName: AppRoutes.takeQuiz,
            featurePath:
                'lib/features/quiz/presentation/pages/take_quiz_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      case AppRoutes.quizResults:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Quiz Results',
            routeName: AppRoutes.quizResults,
            featurePath:
                'lib/features/quiz/presentation/pages/quiz_results_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      case AppRoutes.createQuiz:
        return _buildRoute(
          const _PlaceholderPage(
            title: 'Create Quiz',
            routeName: AppRoutes.createQuiz,
            featurePath:
                'lib/features/quiz/presentation/pages/create_quiz_page.dart',
          ),
          settings: settings,
        );

      // ==========================================
      // Enrollments Feature
      // ==========================================
      case AppRoutes.enrollments:
        return _buildRoute(
          const _PlaceholderPage(
            title: 'Enrollments',
            routeName: AppRoutes.enrollments,
            featurePath:
                'lib/features/enrollments/presentation/pages/enrollments_page.dart',
          ),
          settings: settings,
        );

      case AppRoutes.enrollStudent:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Enroll Student',
            routeName: AppRoutes.enrollStudent,
            featurePath:
                'lib/features/enrollments/presentation/pages/enroll_student_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      // ==========================================
      // Session History Feature
      // ==========================================
      case AppRoutes.sessionHistory:
        return _buildProtectedClassesRoute(
          settings: settings,
          expectedRole: UserRole.teacher,
          arguments: arguments,
          signedInUser: resolveSignedInUser(),
          builder: (user) => SessionHistoryPage(
            teacherId: user.uid,
            teacherName: user.effectiveName,
          ),
        );

      case AppRoutes.sessionDetails:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Session Details',
            routeName: AppRoutes.sessionDetails,
            featurePath:
                'lib/features/session_history/presentation/pages/session_details_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      // ==========================================
      // Profile Feature
      // ==========================================
      case AppRoutes.profile:
        final activeUser = resolveSignedInUser();
        final candidate = arguments is AuthUser ? arguments : activeUser;
        if (candidate != null) {
          return _buildRoute(
            SharedProfilePage(
              userId: candidate.uid,
              userName: candidate.effectiveName,
              email: candidate.email ?? '',
              role: candidate.role ?? UserRole.student,
            ),
            settings: settings,
          );
        }
        return _buildRoute(
          const _PlaceholderPage(
            title: 'Profile',
            routeName: AppRoutes.profile,
            featurePath:
                'lib/features/profile/presentation/pages/profile_page.dart',
          ),
          settings: settings,
        );

      case AppRoutes.editProfile:
        return _buildRoute(
          _PlaceholderPage(
            title: 'Edit Profile',
            routeName: AppRoutes.editProfile,
            featurePath:
                'lib/features/profile/presentation/pages/edit_profile_page.dart',
            arguments: arguments,
          ),
          settings: settings,
        );

      case AppRoutes.settings:
        return _buildRoute(
          const _PlaceholderPage(
            title: 'Settings',
            routeName: AppRoutes.settings,
            featurePath:
                'lib/features/profile/presentation/pages/settings_page.dart',
          ),
          settings: settings,
        );

      // ==========================================
      // Unknown Route (404 Fallback)
      // ==========================================
      default:
        return _errorRoute(settings);
    }
  }

  /// Helper to build a platform-adaptive route with [RouteSettings].
  static Route<dynamic> _buildRoute(
    Widget page, {
    required RouteSettings settings,
  }) {
    return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
  }

  /// Guards role-specific Classes pages against unauthenticated or mismatched-role access.
  static Route<dynamic> _buildProtectedClassesRoute({
    required RouteSettings settings,
    required UserRole expectedRole,
    required Object? arguments,
    required AuthUser? signedInUser,
    required Widget Function(AuthUser user) builder,
  }) {
    final AuthUser? targetUser = arguments is AuthUser
        ? arguments
        : signedInUser;
    if (targetUser == null || targetUser.role != expectedRole) {
      return _unauthorizedRoleRoute(settings, expectedRole: expectedRole);
    }

    if (signedInUser != null) {
      final hasMatchingUid = signedInUser.uid == targetUser.uid;
      final hasCompatibleRole =
          signedInUser.role == null || signedInUser.role == expectedRole;
      if (!hasMatchingUid || !hasCompatibleRole) {
        return _unauthorizedRoleRoute(settings, expectedRole: expectedRole);
      }
    }

    return _buildRoute(builder(targetUser), settings: settings);
  }

  /// Builds an access-denied route when a user attempts to open a restricted role page.
  static Route<dynamic> _unauthorizedRoleRoute(
    RouteSettings settings, {
    UserRole? expectedRole,
  }) {
    final roleMessage = expectedRole == null
        ? 'You do not have permission to view this page.'
        : 'Only ${expectedRole.displayName} accounts can access this page.';

    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (context) {
        return Scaffold(
          appBar: AppBar(title: const Text('Access Denied'), centerTitle: true),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.redAccent,
                    size: 72,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Unauthorized Access',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    roleMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.login,
                          (_) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Helper to build a smooth fade transition route.
  static Route<dynamic> _buildFadeRoute(
    Widget page, {
    required RouteSettings settings,
    Duration duration = const Duration(milliseconds: 350),
  }) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          child: child,
        );
      },
    );
  }

  /// Builds a fallback route when navigation is requested for an unregistered route name.
  static Route<dynamic> _errorRoute(RouteSettings settings) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (context) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Route Not Found'),
            centerTitle: true,
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.redAccent,
                    size: 72,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '404 - Page Not Found',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No route defined for "${settings.name}".',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        Navigator.of(
                          context,
                        ).pushReplacementNamed(AppRoutes.initial);
                      }
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Temporary placeholder widget displayed until the actual feature page is implemented.
///
/// Once you create the actual page in `lib/features/<feature>/presentation/pages/`,
/// simply import it and replace `_PlaceholderPage` in [AppRouter.onGenerateRoute].
class _PlaceholderPage extends StatelessWidget {
  final String title;
  final String routeName;
  final String featurePath;
  final Object? arguments;

  const _PlaceholderPage({
    required this.title,
    required this.routeName,
    required this.featurePath,
    this.arguments,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.5,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.construction_rounded,
                  size: 54,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  routeName,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'This screen is currently under development.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.code_rounded,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Target implementation file:',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        featurePath,
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      if (arguments != null) ...[
                        const Divider(height: 20),
                        Text(
                          'Route Arguments:',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          '$arguments',
                          style: const TextStyle(
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
