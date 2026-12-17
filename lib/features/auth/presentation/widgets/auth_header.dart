import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Top header banner used on authentication screens, showing tracking index and screen title.
class AuthHeader extends StatelessWidget {
  final String categoryTag;
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;

  const AuthHeader({
    super.key,
    required this.categoryTag,
    required this.title,
    this.subtitle,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (onBack != null) ...[
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppColors.primaryNavy,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: 'Back',
                onPressed: onBack,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              categoryTag.toUpperCase(),
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primaryNavy,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
}
