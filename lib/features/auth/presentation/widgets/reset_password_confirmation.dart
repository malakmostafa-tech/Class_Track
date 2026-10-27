import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import 'auth_primary_button.dart';

/// Confirmation screen view displayed after a password reset request is submitted.
///
/// Securely displays the target email without claiming an email was dispatched
/// before Firebase Authentication is wired up.
class ResetPasswordConfirmation extends StatelessWidget {
  final String email;
  final VoidCallback onBackToSignIn;
  final VoidCallback onTryAnotherEmail;

  const ResetPasswordConfirmation({
    super.key,
    required this.email,
    required this.onBackToSignIn,
    required this.onTryAnotherEmail,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 20),
        // Animated icon badge
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.blueLight,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.blueBorder, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandBlue.withValues(alpha: 0.1),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            size: 36,
            color: AppColors.brandBlue,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Check your inbox',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              height: 1.45,
            ),
            children: [
              const TextSpan(text: 'If an account exists for\n'),
              TextSpan(
                text: email,
                style: const TextStyle(
                  color: AppColors.primaryNavy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const TextSpan(
                text: '\npassword reset instructions will be sent shortly.',
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, size: 20, color: AppColors.tealDark),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Remember to check your spam or junk folder if you don\'t see the email within a few minutes.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        AuthPrimaryButton(
          label: 'Back to Sign In',
          icon: Icons.arrow_back_rounded,
          onPressed: onBackToSignIn,
        ),
        const SizedBox(height: 14),
        TextButton(
          onPressed: onTryAnotherEmail,
          style: TextButton.styleFrom(foregroundColor: AppColors.brandBlue),
          child: const Text(
            'Try another email',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
