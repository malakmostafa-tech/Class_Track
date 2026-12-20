import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/student_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../auth/domain/models/user_role.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

/// Screen 15 - Shared Profile (`Your profile` - `Profile` tab).
///
/// Adapts dynamically to both [UserRole.student] and [UserRole.teacher],
/// displaying user details, Account & security actions, Location permissions,
/// Sign out, and app version footer.
class SharedProfilePage extends StatefulWidget {
  final String userId;
  final String userName;
  final String email;
  final UserRole role;
  final String university;
  final String? studentCode;
  final AuthRepository? authRepository;
  final bool showBottomNav;

  const SharedProfilePage({
    super.key,
    required this.userId,
    required this.userName,
    this.email = '',
    this.role = UserRole.student,
    this.university = 'Northbridge University',
    this.studentCode,
    this.authRepository,
    this.showBottomNav = true,
  });

  @override
  State<SharedProfilePage> createState() => _SharedProfilePageState();
}

class _SharedProfilePageState extends State<SharedProfilePage> {
  bool _locationAllowed = true;

  String _resolveEmail() {
    if (widget.email.trim().isNotEmpty) return widget.email;
    try {
      final activeUser =
          (widget.authRepository ?? AppDependencies.authRepository).currentUser;
      if (activeUser?.email != null && activeUser!.email!.isNotEmpty) {
        return activeUser.email!;
      }
    } catch (_) {
      // Ignore if FirebaseAuth is uninitialized in isolated widget tests.
    }
    return widget.role == UserRole.teacher
        ? 'maya.chen@northbridge.edu'
        : 'alex.rivera@northbridge.edu';
  }

  Future<void> _handleSignOut() async {
    try {
      await (widget.authRepository ?? AppDependencies.authRepository).signOut();
    } catch (_) {
      // Allow UI navigation cleanly even if auth isn't initialized in tests.
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  String _resolveUniversity() {
    if (widget.university != 'Northbridge University' &&
        widget.university.trim().isNotEmpty) {
      return widget.university;
    }
    try {
      final activeUser =
          (widget.authRepository ?? AppDependencies.authRepository).currentUser;
      final persisted = activeUser?.university?.trim();
      if (persisted != null && persisted.isNotEmpty) {
        return persisted;
      }
    } catch (_) {
      // Ignore if FirebaseAuth is uninitialized in isolated widget tests.
    }
    return widget.university;
  }

  String _resolveRoleId(bool isStudent) {
    if (widget.studentCode != null && widget.studentCode!.trim().isNotEmpty) {
      return widget.studentCode!;
    }
    try {
      final activeUser =
          (widget.authRepository ?? AppDependencies.authRepository).currentUser;
      final persisted = activeUser?.roleId?.trim();
      if (persisted != null && persisted.isNotEmpty) {
        return persisted;
      }
    } catch (_) {
      // Ignore if FirebaseAuth is uninitialized in isolated widget tests.
    }
    return isStudent ? 'NB24-1048' : 'FAC-${widget.userId.toUpperCase()}';
  }

  void _showPersonalInfoSheet(String resolvedEmail, String resolvedUniversity) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personal information',
                  style: TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                _InfoRow(label: 'Full name', value: widget.userName),
                const SizedBox(height: 10),
                _InfoRow(label: 'Email', value: resolvedEmail),
                const SizedBox(height: 10),
                _InfoRow(label: 'Role', value: widget.role.displayName),
                const SizedBox(height: 10),
                _InfoRow(label: 'University', value: resolvedUniversity),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPrivacyDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privacy & location'),
        content: const Text(
          'ClassTrack checks your location only when you explicitly punch in or submit a location-restricted quiz. No background location tracking is performed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedEmail = _resolveEmail();
    final isStudent = widget.role == UserRole.student;
    final resolvedUniversity = _resolveUniversity();
    final idValue = _resolveRoleId(isStudent);

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: !widget.showBottomNav
          ? null
          : isStudent
              ? StudentBottomNavBar(
                  currentIndex: 3,
                  studentId: widget.userId,
                  studentName: widget.userName,
                )
              : TeacherBottomNavBar(
                  currentIndex: 3,
                  teacherId: widget.userId,
                  teacherName: widget.userName,
                ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '15 / SHARED',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Your profile',
                          style: TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TeacherInitialsAvatar(name: widget.userName, size: 42),
                ],
              ),
              const SizedBox(height: 18),

              // Profile Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TeacherInitialsAvatar(name: widget.userName, size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.userName,
                                style: const TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                resolvedEmail,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        StatusPill.blue(label: widget.role.displayName),
                        const Spacer(),
                        const Text(
                          'Member since 2026',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: AppColors.borderLight),
                    _InfoRow(label: 'University', value: resolvedUniversity),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: isStudent ? 'Student ID' : 'Faculty ID',
                      value: idValue,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Account & security',
                style: TextStyle(
                  color: AppColors.primaryNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Material(
                color: AppColors.cardWhite,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.textMuted,
                      ),
                      title: const Text(
                        'Personal information',
                        style: TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                      onTap: () => _showPersonalInfoSheet(
                      resolvedEmail,
                      resolvedUniversity,
                    ),
                    ),
                    const Divider(height: 1, color: AppColors.borderLight),
                    ListTile(
                      leading: const Icon(
                        Icons.lock_reset_rounded,
                        color: AppColors.textMuted,
                      ),
                      title: const Text(
                        'Change password',
                        style: TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.resetPassword,
                        arguments: resolvedEmail,
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.borderLight),
                    ListTile(
                      leading: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.textMuted,
                      ),
                      title: const Text(
                        'Privacy',
                        style: TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                      onTap: _showPrivacyDialog,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Location permissions',
                style: TextStyle(
                  color: AppColors.primaryNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Location access',
                            style: TextStyle(
                              color: AppColors.primaryNavy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _locationAllowed
                            ? StatusPill.success(label: 'Allowed')
                            : StatusPill.error(label: 'Disabled'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _locationAllowed = !_locationAllowed);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _locationAllowed
                                    ? 'Location access enabled for attendance verification.'
                                    : 'Location access disabled.',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.brandBlue,
                          side: const BorderSide(color: AppColors.borderLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Manage permissions',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No background tracking',
                            style: TextStyle(
                              color: AppColors.primaryNavy,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Location is requested for attendance verification only. Your ID is linked to your account.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _handleSignOut,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.errorLight, width: 1.5),
                    backgroundColor: AppColors.cardWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    'Sign out',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Check-in app • Version 1.0.0',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
