import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Compact semantic pill badge used across teacher screens (Active, Closed,
/// Live quiz, Present, Rejected, Pending, Fall 2026).
class StatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? leadingIcon;
  final EdgeInsetsGeometry padding;

  const StatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.leadingIcon,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  factory StatusPill.blue({Key? key, required String label}) => StatusPill(
        key: key,
        label: label,
        backgroundColor: AppColors.blueLight,
        textColor: AppColors.brandBlue,
      );

  factory StatusPill.success({Key? key, required String label}) => StatusPill(
        key: key,
        label: label,
        backgroundColor: AppColors.tealLight,
        textColor: AppColors.tealDark,
      );

  factory StatusPill.error({Key? key, required String label}) => StatusPill(
        key: key,
        label: label,
        backgroundColor: AppColors.errorLight,
        textColor: AppColors.error,
      );

  factory StatusPill.neutral({Key? key, required String label}) => StatusPill(
        key: key,
        label: label,
        backgroundColor: const Color(0xFFF1F5F9),
        textColor: AppColors.textMuted,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
