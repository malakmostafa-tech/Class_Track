import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../domain/usecases/sign_in_with_email.dart';
import '../../domain/validators/auth_validators.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_password_field.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_snackbar.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/brand_logo.dart';
import '../navigation/auth_role_navigator.dart';
import 'register_page.dart';
import 'reset_password_page.dart';

/// Screen 01: Redesigned ClassTrack Login Screen.
///
/// Features a minimal, modern educational SaaS UI/UX:
/// - Compact ClassTrack brand logo and clear "Welcome back" heading
/// - Balanced email and password fields with inline validation
/// - "Forgot password?" link aligned beside the Password label
/// - Full-width "Sign In" primary action with loading/disabled states
/// - Subtle helper note beneath the button explaining automatic role resolution
/// - Compact, unobtrusive demo account quick-fill row for developer convenience
/// - Prominent, clean "Create account" registration link at the bottom
class SignInPage extends StatefulWidget {
  final VoidCallback? onSignInSuccess;
  final bool showDemoAccounts;
  final SignInWithEmail? signInUseCase;

  const SignInPage({
    super.key,
    this.onSignInSuccess,
    this.showDemoAccounts = kDebugMode,
    this.signInUseCase,
  });

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  bool _isLoading = false;
  bool _hasInteractedEmail = false;
  bool _hasInteractedPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onEmailChanged(String value) {
    if (_hasInteractedEmail) {
      setState(() {
        _emailError = AuthValidators.validateEmail(value);
      });
    }
  }

  void _onPasswordChanged(String value) {
    if (_hasInteractedPassword) {
      setState(() {
        _passwordError = value.trim().isEmpty ? 'Password is required.' : null;
      });
    }
  }

  bool _validateAll() {
    setState(() {
      _hasInteractedEmail = true;
      _hasInteractedPassword = true;
      _emailError = AuthValidators.validateEmail(_emailController.text);
      _passwordError = _passwordController.text.trim().isEmpty
          ? 'Password is required.'
          : null;
    });

    return _emailError == null && _passwordError == null;
  }

  Future<void> _handleSignIn() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    if (!_validateAll()) return;

    setState(() => _isLoading = true);

    final signIn = widget.signInUseCase ?? AppDependencies.signInWithEmail;
    try {
      final user = await signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;
      if (user.role == null) {
        setState(() => _isLoading = false);
        AuthSnackBar.showError(
          context,
          'Your account role is missing or invalid. Please contact support.',
        );
        return;
      }

      setState(() => _isLoading = false);

      AuthSnackBar.showSuccess(
        context,
        'Signed in successfully as ${user.effectiveName}!',
      );

      if (widget.onSignInSuccess != null) {
        widget.onSignInSuccess!.call();
        return;
      }

      AuthRoleNavigator.navigateToClassesForUser(context, user);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _handleAuthFailure(failure);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AuthSnackBar.showError(context, 'Unexpected error: $e');
    }
  }

  void _handleAuthFailure(AuthFailure failure) {
    setState(() {
      _isLoading = false;
      switch (failure.field) {
        case AuthErrorField.email:
          _emailError = failure.message;
        case AuthErrorField.password:
          _passwordError = failure.message;
        case AuthErrorField.general:
          break;
      }
    });
    if (failure.field == AuthErrorField.general) {
      AuthSnackBar.showError(context, failure.message);
    }
  }

  void _fillDemoCredentials({required bool isStudent}) {
    setState(() {
      _emailController.text = isStudent
          ? 'student.demo@classtrack.edu'
          : 'teacher.demo@classtrack.edu';
      _passwordController.text = 'ClassTrack2026!';
      _hasInteractedEmail = true;
      _hasInteractedPassword = true;
      _emailError = null;
      _passwordError = null;
    });
  }

  void _navigateToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RegisterPage(onRegisterSuccess: widget.onSignInSuccess),
      ),
    );
  }

  void _navigateToForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ResetPasswordPage(initialEmail: _emailController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEmailValid =
        _hasInteractedEmail &&
        _emailError == null &&
        _emailController.text.trim().isNotEmpty;

    return AuthLayout(
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'New to ClassTrack? ',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          TextButton(
            onPressed: _isLoading ? null : _navigateToRegister,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brandBlue,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Create account',
              style: TextStyle(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Compact ClassTrack Logo
          const BrandLogo(iconSize: 36, fontSize: 20),
          const SizedBox(height: 18),

          // 2. Heading & Subtitle
          const Text(
            'Welcome back',
            style: TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sign in to continue to ClassTrack',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 24),

          // 3. Email Field
          AuthTextField(
            label: 'Email',
            hintText: 'name@university.edu',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            prefixIcon: Icons.mail_outline_rounded,
            errorText: _emailError,
            isValid: isEmailValid,
            enabled: !_isLoading,
            autofillHints: const [AutofillHints.email],
            onChanged: _onEmailChanged,
            onFocusChanged: (isFocused) {
              if (!isFocused && !_hasInteractedEmail) {
                setState(() {
                  _hasInteractedEmail = true;
                  _emailError = AuthValidators.validateEmail(
                    _emailController.text,
                  );
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // 4. Password Field with "Forgot password?" directly beside the label
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Password',
                style: TextStyle(
                  color: AppColors.primaryNavy,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              GestureDetector(
                onTap: _isLoading ? null : _navigateToForgotPassword,
                child: const Text(
                  'Forgot password?',
                  style: TextStyle(
                    color: AppColors.brandBlue,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AuthPasswordField(
            label: null,
            hintText: '••••••••••••',
            controller: _passwordController,
            textInputAction: TextInputAction.done,
            errorText: _passwordError,
            enabled: !_isLoading,
            onChanged: _onPasswordChanged,
            onSubmitted: (_) => _handleSignIn(),
            onFocusChanged: (isFocused) {
              if (!isFocused && !_hasInteractedPassword) {
                setState(() {
                  _hasInteractedPassword = true;
                  _passwordError = _passwordController.text.trim().isEmpty
                      ? 'Password is required.'
                      : null;
                });
              }
            },
          ),
          const SizedBox(height: 20),

          // 5. Primary Sign In Action
          AuthPrimaryButton(
            label: 'Sign In',
            icon: Icons.arrow_forward_rounded,
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _handleSignIn,
          ),
          const SizedBox(height: 12),

          // 6. Subtle Informational Helper Note
          const Center(
            child: Text(
              'Your role is identified automatically after sign in.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),

          // 7. Compact Demo Accounts Section (Enabled in debug mode for quick testing)
          if (widget.showDemoAccounts) ...[
            const SizedBox(height: 18),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(
                      Icons.flash_on_rounded,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Demo accounts: ',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    InkWell(
                      onTap: _isLoading
                          ? null
                          : () => _fillDemoCredentials(isStudent: true),
                      borderRadius: BorderRadius.circular(4),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          'Student',
                          style: TextStyle(
                            color: AppColors.brandBlue,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const Text(
                      '|',
                      style: TextStyle(
                        color: AppColors.borderLight,
                        fontSize: 11,
                      ),
                    ),
                    InkWell(
                      onTap: _isLoading
                          ? null
                          : () => _fillDemoCredentials(isStudent: false),
                      borderRadius: BorderRadius.circular(4),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          'Teacher',
                          style: TextStyle(
                            color: AppColors.brandBlue,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
