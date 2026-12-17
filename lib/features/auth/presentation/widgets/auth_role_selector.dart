import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/models/user_role.dart';

/// Interactive segmented role switcher between Student and Teacher.
///
/// Features distinct selected/unselected visual states, icons, and smooth transitions.
class AuthRoleSelector extends StatelessWidget {
  final UserRole selectedRole;
  final ValueChanged<UserRole> onRoleChanged;
  final bool enabled;

  const AuthRoleSelector({
    super.key,
    required this.selectedRole,
    required this.onRoleChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "I'm joining as a",
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: _RoleSegmentButton(
                  role: UserRole.student,
                  isSelected: selectedRole.isStudent,
                  icon: Icons.school_outlined,
                  activeIcon: Icons.school_rounded,
                  label: 'Student',
                  onTap: enabled ? () => onRoleChanged(UserRole.student) : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _RoleSegmentButton(
                  role: UserRole.teacher,
                  isSelected: selectedRole.isTeacher,
                  icon: Icons.co_present_outlined,
                  activeIcon: Icons.co_present_rounded,
                  label: 'Teacher',
                  onTap: enabled ? () => onRoleChanged(UserRole.teacher) : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoleSegmentButton extends StatelessWidget {
  final UserRole role;
  final bool isSelected;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final VoidCallback? onTap;

  const _RoleSegmentButton({
    required this.role,
    required this.isSelected,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.cardWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.brandBlue : Colors.transparent,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.brandBlue.withValues(alpha: 0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 18,
              color: isSelected ? AppColors.brandBlue : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.brandBlue : AppColors.textMuted,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
