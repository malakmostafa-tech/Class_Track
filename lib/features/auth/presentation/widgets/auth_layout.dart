import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Responsive, keyboard-aware layout for all ClassTrack authentication screens.
///
/// Ensures the form is centered and readable on tablets and desktops while
/// adapting smoothly to small mobile viewports without layout overflow.
class AuthLayout extends StatelessWidget {
  final Widget child;
  final Widget? footer;
  final EdgeInsets padding;
  final double maxWidth;

  const AuthLayout({
    super.key,
    required this.child,
    this.footer,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
    this.maxWidth = 460,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  child,
                  if (footer != null) ...[
                    const SizedBox(height: 24),
                    footer!,
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
