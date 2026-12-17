import 'package:flutter/material.dart';

import '../../app/router/app_routes.dart';
import '../../features/auth/domain/entities/auth_user.dart';
import '../../features/auth/domain/models/user_role.dart';
import '../constants/app_colors.dart';

/// Shared 4-tab bottom navigation bar for the Student flow:
/// Home, My Classes, Attendance, Profile.
class StudentBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final String studentId;
  final String studentName;
  final ValueChanged<int>? onTabSelected;

  const StudentBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.studentId,
    required this.studentName,
    this.onTabSelected,
  });

  static void navigateToTab(
    BuildContext context, {
    required int index,
    required String studentId,
    required String studentName,
  }) {
    final userArgs = AuthUser(
      uid: studentId,
      email: '',
      displayName: studentName,
      role: UserRole.student,
    );

    final route = switch (index) {
      0 => AppRoutes.dashboard,
      1 => AppRoutes.studentClasses,
      2 => AppRoutes.attendance,
      3 => AppRoutes.profile,
      _ => AppRoutes.dashboard,
    };

    Navigator.of(context).pushReplacementNamed(route, arguments: userArgs);
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      _StudentNavItem(
        label: 'Home',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      _StudentNavItem(
        label: 'My Classes',
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
      ),
      _StudentNavItem(
        label: 'Attendance',
        icon: Icons.fact_check_outlined,
        activeIcon: Icons.fact_check_rounded,
      ),
      _StudentNavItem(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];

    return Material(
      color: AppColors.cardWhite,
      child: Container(
        decoration: const BoxDecoration(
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
                          studentId: studentId,
                          studentName: studentName,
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
      ),
    );
  }
}

class _StudentNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _StudentNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
