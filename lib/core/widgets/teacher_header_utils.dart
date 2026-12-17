import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Circular initials avatar badge shown in Teacher headers (e.g., `MC`).
class TeacherInitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final VoidCallback? onTap;

  const TeacherInitialsAvatar({
    super.key,
    required this.name,
    this.size = 42,
    this.onTap,
  });

  /// Extracts up to two uppercase initials while ignoring common academic titles.
  static String extractInitials(String rawName) {
    final cleaned = rawName
        .replaceAll(RegExp(r'^(dr|prof|mr|ms|mrs)\.?\s+', caseSensitive: false), '')
        .trim();
    if (cleaned.isEmpty) return 'CT';

    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Extracts the teacher's friendly first name without academic prefix.
  static String firstName(String rawName) {
    final cleaned = rawName
        .replaceAll(RegExp(r'^(dr|prof|mr|ms|mrs)\.?\s+', caseSensitive: false), '')
        .trim();
    if (cleaned.isEmpty) return 'Doctor';
    return cleaned.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final initials = extractInitials(name);
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.blueLight,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.brandBlue,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );

    if (onTap == null) return circle;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      child: circle,
    );
  }
}

/// Standard section header with bold title and optional trailing action link.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          Flexible(
            child: TextButton(
              onPressed: onActionTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brandBlue,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
