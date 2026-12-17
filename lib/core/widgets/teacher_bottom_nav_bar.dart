import 'package:flutter/material.dart';

import '../../app/router/app_routes.dart';
import '../../features/auth/domain/entities/auth_user.dart';
import '../../features/auth/domain/models/user_role.dart';
import '../constants/app_colors.dart';

/// Shared 4-tab bottom navigation bar for the Teacher flow:
/// Dashboard, Classes, Sessions, Profile.
class TeacherBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final String teacherId;
  final String teacherName;
  final ValueChanged<int>? onTabSelected;

  const TeacherBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.teacherId,
    required this.teacherName,
    this.onTabSelected,
  });

  static void navigateToTab(
    BuildContext context, {
    required int index,
    required String teacherId,
    required String teacherName,
  }) {
    final userArgs = AuthUser(
      uid: teacherId,
      email: '',
      displayName: teacherName,
      role: UserRole.teacher,
    );

    final route = switch (index) {
      0 => AppRoutes.dashboard,
      1 => AppRoutes.teacherClasses,
      2 => AppRoutes.sessionHistory,
      3 => AppRoutes.profile,
      _ => AppRoutes.dashboard,
    };

    Navigator.of(context).pushReplacementNamed(route, arguments: userArgs);
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      _NavItem(
        label: 'Dashboard',
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
      ),
      _NavItem(
        label: 'Classes',
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
      ),
      _NavItem(
        label: 'Sessions',
        icon: Icons.timer_outlined,
        activeIcon: Icons.timer_rounded,
      ),
      _NavItem(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardWhite,
        border: Border(
          top: BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == currentIndex;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    if (isSelected) return;
                    if (onTabSelected != null) {
                      onTabSelected!(index);
                    } else {
                      navigateToTab(
                        context,
                        index: index,
                        teacherId: teacherId,
                        teacherName: teacherName,
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.blueLight
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 21,
                            color: isSelected
                                ? AppColors.brandBlue
                                : AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.brandBlue
                                : AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
