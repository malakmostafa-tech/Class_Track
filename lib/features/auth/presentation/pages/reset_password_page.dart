import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../domain/usecases/send_password_reset_email.dart';
import '../../domain/validators/auth_validators.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_info_card.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_snackbar.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/reset_password_confirmation.dart';

/// Screen 03: Reset Password / Forgot Password screen for ClassTrack.
///
/// Features client-side email format validation, loading state, security disclaimer,
/// and a dedicated confirmation state backed by [SendPasswordResetEmail].
class ResetPasswordPage extends StatefulWidget {
  final String? initialEmail;
  final SendPasswordResetEmail? sendPasswordResetEmailUseCase;

  const ResetPasswordPage({
    super.key,
    this.initialEmail,
    this.sendPasswordResetEmailUseCase,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  late final TextEditingController _emailController;
  String? _emailError;
  bool _isLoading = false;
  bool _hasInteracted = false;
  bool _isSubmittedSuccess = false;
  String _submittedEmail = '';

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onEmailChanged(String value) {
    if (_hasInteracted) {
      setState(() {
        _emailError = AuthValidators.validateEmail(value);
      });
    }
  }

  Future<void> _handleSendResetLink() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _hasInteracted = true;
      _emailError = AuthValidators.validateEmail(_emailController.text);
    });

    if (_emailError != null) return;

    setState(() => _isLoading = true);

    final sendResetEmail =
        widget.sendPasswordResetEmailUseCase ??
        AppDependencies.sendPasswordResetEmail;
    final email = _emailController.text.trim();

    try {
      await sendResetEmail(email: email);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isSubmittedSuccess = true;
        _submittedEmail = email;
      });
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      // Preserve user privacy when an account does not exist.
      if (failure.code == 'user-not-found') {
        setState(() {
          _isLoading = false;
          _isSubmittedSuccess = true;
          _submittedEmail = email;
        });
        return;
      }
      setState(() {
        _isLoading = false;
        if (failure.field == AuthErrorField.email) {
          _emailError = failure.message;
        }
      });
      if (failure.field != AuthErrorField.email) {
        AuthSnackBar.showError(context, failure.message);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AuthSnackBar.showError(context, 'Unexpected error: $e');
    }
  }

  void _resetToForm() {
    setState(() {
      _isSubmittedSuccess = false;
      _hasInteracted = false;
      _emailError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      footer: !_isSubmittedSuccess
          ? Center(
              child: TextButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brandBlue,
                ),
                child: const Text(
                  'Back to Sign In',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            )
          : null,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _isSubmittedSuccess
            ? ResetPasswordConfirmation(
                key: const ValueKey('confirmation_view'),
                email: _submittedEmail,
                onBackToSignIn: () => Navigator.of(context).pop(),
                onTryAnotherEmail: _resetToForm,
              )
            : Column(
                key: const ValueKey('form_view'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthHeader(
                    categoryTag: '',
                    title: 'Reset your password',
                    onBack: _isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 24),

                  // Key icon avatar
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.blueLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.blueBorder,
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.key_rounded,
                      color: AppColors.brandBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    "Let's get you\nback to class.",
                    style: TextStyle(
                      color: AppColors.primaryNavy,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Enter the email linked to your account. We'll send you a secure password reset link.",
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Email field
                  AuthTextField(
                    label: 'Email',
                    hintText: 'Enter your email address',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.mail_outline_rounded,
                    errorText: _emailError,
                    enabled: !_isLoading,
                    onChanged: _onEmailChanged,
                    onSubmitted: (_) => _handleSendResetLink(),
                    onFocusChanged: (isFocused) {
                      if (!isFocused && !_hasInteracted) {
                        setState(() {
                          _hasInteracted = true;
                          _emailError = AuthValidators.validateEmail(
                            _emailController.text,
                          );
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 24),

                  // Primary Send Reset Link Button
                  AuthPrimaryButton(
                    label: 'Send reset link',
                    icon: Icons.arrow_forward_rounded,
                    isLoading: _isLoading,
                    onPressed: _handleSendResetLink,
                  ),
                  const SizedBox(height: 20),

                  // Security / Privacy Note
                  const AuthInfoCard(
                    title: 'Check your inbox',
                    description: 'For your security, we\'ll show the same confirmation whether or not an account exists.',
                  ),
                ],
              ),
      ),
    );
  }
}
