import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import 'auth_text_field.dart';

/// Password input field with an interactive show/hide visibility toggle and clean feedback.
class AuthPasswordField extends StatefulWidget {
  final String? label;
  final String hintText;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<bool>? onFocusChanged;
  final FocusNode? focusNode;

  const AuthPasswordField({
    super.key,
    this.label = 'Password',
    this.hintText = '••••••••••••',
    required this.controller,
    this.textInputAction = TextInputAction.done,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.onFocusChanged,
    this.focusNode,
  });

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscureText = true;

  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthTextField(
      label: widget.label,
      hintText: widget.hintText,
      controller: widget.controller,
      obscureText: _obscureText,
      prefixIcon: Icons.lock_outline_rounded,
      textInputAction: widget.textInputAction,
      errorText: widget.errorText,
      helperText: widget.helperText,
      enabled: widget.enabled,
      focusNode: widget.focusNode,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onFocusChanged: widget.onFocusChanged,
      autofillHints: const [AutofillHints.password],
      suffixIcon: IconButton(
        icon: Icon(
          _obscureText
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 20,
          color: AppColors.textMuted,
        ),
        tooltip: _obscureText ? 'Show password' : 'Hide password',
        onPressed: widget.enabled ? _toggleVisibility : null,
      ),
    );
  }
}
