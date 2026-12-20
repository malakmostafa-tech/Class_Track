import 'dart:async';
import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/class_track_logo.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/navigation/auth_role_navigator.dart';

/// The initial splash screen displaying the centered ClassTrack logo and
/// value proposition with a smooth entrance animation, before navigating
/// to the onboarding/intro screen.
class SplashPage extends StatefulWidget {
  /// Optional duration before auto-navigating to the intro screen.
  final Duration displayDuration;

  /// Optional route name to navigate to after splash timeout. Defaults to [AppRoutes.intro].
  final String nextRoute;

  /// Optional [AuthRepository] override for testing session restoration.
  final AuthRepository? authRepository;

  const SplashPage({
    super.key,
    this.displayDuration = const Duration(milliseconds: 2200),
    this.nextRoute = AppRoutes.intro,
    this.authRepository,
  });

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  Timer? _navigationTimer;
  bool _hasNavigated = false;
  AuthUser? _restoredUser;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    final CurvedAnimation curvedAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(curvedAnimation);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.08),
      end: Offset.zero,
    ).animate(curvedAnimation);

    _animationController.forward();
    _restoreSession();
    _scheduleNavigation();
  }

  Future<void> _restoreSession() async {
    if (widget.nextRoute != AppRoutes.intro) return;
    try {
      final repo = widget.authRepository ?? AppDependencies.authRepository;
      _restoredUser = await repo.restoreCurrentUser();
    } catch (_) {
      // Unauthenticated or uninitialized Firebase in isolated tests.
    }
  }

  void _scheduleNavigation() {
    _navigationTimer = Timer(widget.displayDuration, _navigateToNextScreen);
  }

  void _navigateToNextScreen() {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;
    _navigationTimer?.cancel();

    final restored = _restoredUser;
    if (widget.nextRoute == AppRoutes.intro && restored?.role != null) {
      AuthRoleNavigator.navigateToClassesForUser(context, restored!);
      return;
    }

    Navigator.of(context).pushReplacementNamed(widget.nextRoute);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;

    final Color backgroundColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final Color subtitleColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _navigateToNextScreen,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Brand Logo with Graduation Mortarboard & ClassTrack Name
                    ClassTrackLogo.splash(
                      iconSize: 52,
                      fontSize: 28,
                    ),
                    const SizedBox(height: 18),

                    // Value proposition subtitle
                    Text(
                      'University attendance,\nconnected to your classroom.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.1,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
