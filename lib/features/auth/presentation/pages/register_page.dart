import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../domain/models/user_role.dart';
import '../../domain/usecases/register_with_email.dart';
import '../../domain/validators/auth_validators.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_password_field.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_role_selector.dart';
import '../widgets/auth_snackbar.dart';
import '../widgets/auth_text_field.dart';
import '../navigation/auth_role_navigator.dart';

/// Screen 02: Create Account / Registration screen for ClassTrack.
///
/// Features dynamic role switching (Student vs Teacher), comprehensive client-side
/// validation, password match verification, university selection, and terms agreement.
class RegisterPage extends StatefulWidget {
  final VoidCallback? onRegisterSuccess;
  final RegisterWithEmail? registerUseCase;

  const RegisterPage({
    super.key,
    this.onRegisterSuccess,
    this.registerUseCase,
  });

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  UserRole _selectedRole = UserRole.student;

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _roleIdController = TextEditingController();

  String? _selectedUniversity = 'Cairo University';
  bool _acceptedTerms = false;
  bool _isLoading = false;

  // Error state trackers
  String? _fullNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _roleIdError;
  String? _universityError;
  String? _termsError;
  String? _roleError;

  // Interaction trackers (don't show errors on initial load)
  bool _hasInteractedName = false;
  bool _hasInteractedEmail = false;
  bool _hasInteractedPassword = false;
  bool _hasInteractedConfirm = false;
  bool _hasInteractedRoleId = false;

  final List<String> _universities = const [
    'The American University',
    'Cairo University',
    'Ain Shams University',
    'Giza University',
    'Mansoura University',
    'Fayoum University',
    'Port Said University',
    'Menoufia University',
    'Assiut University',
    'Sohag University',
    'Helwan University',
    'Alexandria University',
    'Minia University',
    'New Cairo University',
    'Future University in Egypt',
    'Zewail City of Science and Technology',
    'British University in Egypt',
    'New Cairo Technological University',
    'International Languages and Translations University (ILT)',
  ];

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _roleIdController.dispose();
    super.dispose();
  }

  void _onRoleChanged(UserRole newRole) {
    if (_selectedRole == newRole) return;
    setState(() {
      _selectedRole = newRole;
      _roleError = null;
      // Clear role-specific validation error on role switch
      _roleIdError = null;
      _hasInteractedRoleId = false;
    });
  }

  void _onNameChanged(String value) {
    if (_hasInteractedName) {
      setState(() {
        _fullNameError = AuthValidators.validateFullName(value);
      });
    }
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
        _passwordError = AuthValidators.validatePassword(value);
        if (_hasInteractedConfirm &&
            _confirmPasswordController.text.isNotEmpty) {
          _confirmPasswordError = AuthValidators.validateConfirmPassword(
            _confirmPasswordController.text,
            value,
          );
        }
      });
    }
  }

  void _onConfirmPasswordChanged(String value) {
    if (_hasInteractedConfirm) {
      setState(() {
        _confirmPasswordError = AuthValidators.validateConfirmPassword(
          value,
          _passwordController.text,
        );
      });
    }
  }

  void _onRoleIdChanged(String value) {
    if (_hasInteractedRoleId) {
      setState(() {
        _roleIdError = AuthValidators.validateRoleId(value, _selectedRole);
      });
    }
  }

  bool _validateForm() {
    setState(() {
      _hasInteractedName = true;
      _hasInteractedEmail = true;
      _hasInteractedPassword = true;
      _hasInteractedConfirm = true;
      _hasInteractedRoleId = true;

      _fullNameError = AuthValidators.validateFullName(
        _fullNameController.text,
      );
      _emailError = AuthValidators.validateEmail(_emailController.text);
      _passwordError = AuthValidators.validatePassword(
        _passwordController.text,
      );
      _confirmPasswordError = AuthValidators.validateConfirmPassword(
        _confirmPasswordController.text,
        _passwordController.text,
      );
      _roleIdError = AuthValidators.validateRoleId(
        _roleIdController.text,
        _selectedRole,
      );
      _universityError = AuthValidators.validateUniversity(_selectedUniversity);
      _termsError = AuthValidators.validateTermsAgreement(_acceptedTerms);
      _roleError = AuthValidators.validateRole(_selectedRole);
    });

    return _fullNameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _confirmPasswordError == null &&
        _roleIdError == null &&
        _universityError == null &&
        _termsError == null &&
        _roleError == null;
  }

  Future<void> _handleRegister() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    if (!_validateForm()) return;

    setState(() => _isLoading = true);

    final register = widget.registerUseCase ?? AppDependencies.registerWithEmail;
    try {
      final user = await register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _fullNameController.text.trim(),
        role: _selectedRole,
        university: _selectedUniversity?.trim(),
        roleId: _roleIdController.text.trim(),
      );

      if (!mounted) return;
      if (user.role == null) {
        setState(() => _isLoading = false);
        AuthSnackBar.showError(
          context,
          'Unable to determine your account role. Please try again.',
        );
        return;
      }

      setState(() => _isLoading = false);

      AuthSnackBar.showSuccess(
        context,
        'Welcome, ${user.effectiveName}! Account created.',
      );

      if (widget.onRegisterSuccess != null) {
        widget.onRegisterSuccess!.call();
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
            'Already have an account? ',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brandBlue,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Sign in',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthHeader(
            categoryTag: '',
            title: 'Create your account',
            subtitle: 'Join your university classroom',
            onBack: _isLoading ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),

          // Role Segmented Switcher
          AuthRoleSelector(
            selectedRole: _selectedRole,
            onRoleChanged: _onRoleChanged,
            enabled: !_isLoading,
          ),
          const SizedBox(height: 18),

          // Full Name
          AuthTextField(
            label: 'Full name',
            hintText: 'Alex Rivera',
            controller: _fullNameController,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            prefixIcon: Icons.person_outline_rounded,
            errorText: _fullNameError,
            enabled: !_isLoading,
            autofillHints: const [AutofillHints.name],
            onChanged: _onNameChanged,
            onFocusChanged: (isFocused) {
              if (!isFocused && !_hasInteractedName) {
                setState(() {
                  _hasInteractedName = true;
                  _fullNameError = AuthValidators.validateFullName(
                    _fullNameController.text,
                  );
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // Email
          AuthTextField(
            label: 'Email',
            hintText: 'alex.rivera@northbridge.edu',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            prefixIcon: Icons.mail_outline_rounded,
            errorText: _emailError,
            isValid: isEmailValid,
            helperText: isEmailValid ? 'Email verified in format' : null,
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

          // Password
          AuthPasswordField(
            label: 'Password',
            hintText: '••••••••••••',
            controller: _passwordController,
            textInputAction: TextInputAction.next,
            errorText: _passwordError,
            helperText: _passwordError == null
                ? 'At least 8 characters · Includes a number'
                : null,
            enabled: !_isLoading,
            onChanged: _onPasswordChanged,
            onFocusChanged: (isFocused) {
              if (!isFocused && !_hasInteractedPassword) {
                setState(() {
                  _hasInteractedPassword = true;
                  _passwordError = AuthValidators.validatePassword(
                    _passwordController.text,
                  );
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // Confirm Password
          AuthPasswordField(
            label: 'Confirm password',
            hintText: '••••••••••••',
            controller: _confirmPasswordController,
            textInputAction: TextInputAction.next,
            errorText: _confirmPasswordError,
            enabled: !_isLoading,
            onChanged: _onConfirmPasswordChanged,
            onFocusChanged: (isFocused) {
              if (!isFocused && !_hasInteractedConfirm) {
                setState(() {
                  _hasInteractedConfirm = true;
                  _confirmPasswordError =
                      AuthValidators.validateConfirmPassword(
                        _confirmPasswordController.text,
                        _passwordController.text,
                      );
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // University Dropdown
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'University',
                style: TextStyle(
                  color: AppColors.primaryNavy,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _universityError != null
                        ? AppColors.errorRed
                        : AppColors.borderLight,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _universities.contains(_selectedUniversity)
                        ? _selectedUniversity
                        : (_universities.isNotEmpty
                              ? _universities.first
                              : null),
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textMuted,
                    ),
                    items: _universities.map((uni) {
                      return DropdownMenuItem(
                        value: uni,
                        child: Text(
                          uni,
                          style: const TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) {
                            setState(() {
                              _selectedUniversity = val;
                              _universityError = null;
                            });
                          },
                  ),
                ),
              ),
              if (_universityError != null) ...[
                const SizedBox(height: 5),
                Text(
                  _universityError!,
                  style: const TextStyle(
                    color: AppColors.errorRed,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Dynamic Role-specific ID (Student ID or Teacher/Staff ID)
          AuthTextField(
            label: _selectedRole.idLabel,
            hintText: _selectedRole.idPlaceholder,
            controller: _roleIdController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.badge_outlined,
            errorText: _roleIdError,
            helperText: _roleIdError == null
                ? _selectedRole.idHelperText
                : null,
            enabled: !_isLoading,
            onChanged: _onRoleIdChanged,
            onSubmitted: (_) => _handleRegister(),
            onFocusChanged: (isFocused) {
              if (!isFocused && !_hasInteractedRoleId) {
                setState(() {
                  _hasInteractedRoleId = true;
                  _roleIdError = AuthValidators.validateRoleId(
                    _roleIdController.text,
                    _selectedRole,
                  );
                });
              }
            },
          ),
          const SizedBox(height: 18),

          // Terms and Privacy Checkbox
          InkWell(
            onTap: _isLoading
                ? null
                : () {
                    setState(() {
                      _acceptedTerms = !_acceptedTerms;
                      if (_acceptedTerms) _termsError = null;
                    });
                  },
            borderRadius: BorderRadius.circular(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _acceptedTerms,
                    activeColor: AppColors.brandBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: BorderSide(
                      color: _termsError != null
                          ? AppColors.errorRed
                          : AppColors.textMuted,
                      width: 1.5,
                    ),
                    onChanged: _isLoading
                        ? null
                        : (val) {
                            setState(() {
                              _acceptedTerms = val ?? false;
                              if (_acceptedTerms) _termsError = null;
                            });
                          },
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'By creating an account, you agree to the Terms of Service and Privacy Policy.',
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
          if (_termsError != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 32.0),
              child: Text(
                _termsError!,
                style: const TextStyle(
                  color: AppColors.errorRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Primary Create Account Button
          AuthPrimaryButton(
            label: 'Create account',
            isLoading: _isLoading,
            onPressed: _handleRegister,
          ),
        ],
      ),
    );
  }
}
