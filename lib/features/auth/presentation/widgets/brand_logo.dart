import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Reusable ClassTrack brand logo component displaying the academic icon and application name.
class BrandLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final MainAxisAlignment alignment;

  const BrandLogo({
    super.key,
    this.iconSize = 42,
    this.fontSize = 22,
    this.alignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: AppColors.brandBlue,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandBlue.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            Icons.school_rounded,
            color: Colors.white,
            size: iconSize * 0.58,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'ClassTrack',
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }
}
