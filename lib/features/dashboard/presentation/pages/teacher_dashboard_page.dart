import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/teacher_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../attendance/domain/entities/attendance_session.dart';
import '../../../attendance/presentation/pages/live_session_page.dart';
import '../../../attendance/presentation/pages/start_session_page.dart';
import '../../../attendance/presentation/state/attendance_session_cubit.dart';
import '../../../attendance/presentation/utils/attendance_cubit_resolver.dart';
import '../../../attendance/presentation/utils/session_formatters.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/domain/models/user_role.dart';
import '../../../classes/domain/entities/class_entity.dart';
import '../../../classes/presentation/bloc/classes_cubit.dart';
import '../../../classes/presentation/bloc/classes_state.dart';
import '../../../classes/presentation/pages/class_details_page.dart';
import '../../../classes/presentation/widgets/class_card.dart';
import '../../../classes/presentation/widgets/create_class_dialog.dart';

/// Screen 04 - Teacher Dashboard (`Dashboard` tab).
///
/// Displays greeting header with initials avatar, summary KPI cards,
/// live session monitor banner, `+ Create class` and `Start session` quick
/// actions, `Your classes` preview, `Recent attendance` summary, and bottom nav.
class TeacherDashboardPage extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final AttendanceSessionCubit? attendanceCubit;
  final bool showBottomNav;

  const TeacherDashboardPage({
    super.key,
    required this.teacherId,
    this.teacherName = 'Doctor',
    this.attendanceCubit,
    this.showBottomNav = true,
  });

  @override
  State<TeacherDashboardPage> createState() => _TeacherDashboardPageState();
}

class _TeacherDashboardPageState extends State<TeacherDashboardPage> {
  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  void _loadClasses() {
    try {
      context.read<ClassesCubit>().loadTeacherClasses(widget.teacherId);
    } catch (_) {
      // ClassesCubit may not be mounted in isolated widget tests.
    }
  }

  String _greetingPrefix(DateTime now) {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _openCreateClassDialog() {
    CreateClassDialog.show(
      context: context,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      onSubmit: (params) {
        context.read<ClassesCubit>().createClass(params);
      },
    );
  }

  void _openStartSession(
    BuildContext innerContext,
    List<ClassEntity> classes,
  ) {
    final activeClass = classes.where((c) => c.isActive).firstOrNull;
    Navigator.of(innerContext).push(
      MaterialPageRoute<void>(
        builder: (_) => StartSessionPage(
          teacherId: widget.teacherId,
          teacherName: widget.teacherName,
          initialClass: activeClass,
          availableClasses: classes.isNotEmpty ? classes : null,
          attendanceCubit: innerContext.read<AttendanceSessionCubit>(),
        ),
      ),
    );
  }

  void _openMonitorSession(
    BuildContext innerContext,
    AttendanceSession session,
  ) {
    Navigator.of(innerContext).push(
      MaterialPageRoute<void>(
        builder: (_) => LiveSessionPage(
          sessionId: session.id,
          initialSession: session,
          teacherId: widget.teacherId,
          teacherName: widget.teacherName,
          attendanceCubit: innerContext.read<AttendanceSessionCubit>(),
        ),
      ),
    );
  }

  void _openClassesTab() {
    TeacherBottomNavBar.navigateToTab(
      context,
      index: 1,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
    );
  }

  void _openSessionsTab() {
    TeacherBottomNavBar.navigateToTab(
      context,
      index: 2,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
    );
  }

  void _openProfileTab() {
    TeacherBottomNavBar.navigateToTab(
      context,
      index: 3,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: widget.attendanceCubit,
      child: Builder(
        builder: (innerContext) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final attCubit = innerContext.read<AttendanceSessionCubit>();
            if (!attCubit.state.isLoading && attCubit.state.sessions.isEmpty) {
              attCubit.loadTeacherSessions(widget.teacherId);
            }
          });

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: widget.showBottomNav
                ? TeacherBottomNavBar(
                    currentIndex: 0,
                    teacherId: widget.teacherId,
                    teacherName: widget.teacherName,
                  )
                : null,
            body: SafeArea(
              child: BlocListener<ClassesCubit, ClassesState>(
                listener: (context, state) {
                  if (state is ClassCreatedSuccess) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Class "${state.newClass.name}" created! Join code: ${state.newClass.joinCode}',
                        ),
                        backgroundColor: AppColors.tealDark,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    _loadClasses();
                  } else if (state is ClassesError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: AppColors.errorRed,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                child: BlocBuilder<ClassesCubit, ClassesState>(
                  builder: (context, classesState) {
                    final List<ClassEntity> classes =
                        classesState is TeacherClassesLoaded
                            ? classesState.classes
                            : const [];

                    return BlocBuilder<
                      AttendanceSessionCubit,
                      AttendanceSessionState
                    >(
                      builder: (attContext, attState) {
                        return _buildBody(
                          attContext,
                          classes: classes,
                          isClassesLoading: classesState is ClassesLoading,
                          attendanceState: attState,
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext innerContext, {
    required List<ClassEntity> classes,
    required bool isClassesLoading,
    required AttendanceSessionState attendanceState,
  }) {
    final now = DateTime.now();
    final firstName = TeacherInitialsAvatar.firstName(widget.teacherName);
    final totalStudents = classes.fold<int>(
      0,
      (sum, item) => sum + item.studentCount,
    );
    final activeSession = attendanceState.activeSession;
    final recentSession = attendanceState.historySessions.firstOrNull;

    return RefreshIndicator(
      color: AppColors.brandBlue,
      onRefresh: () async {
        _loadClasses();
        await innerContext
            .read<AttendanceSessionCubit>()
            .loadTeacherSessions(widget.teacherId);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '04 / TEACHER',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_greetingPrefix(now)}, $firstName',
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        SessionFormatters.fullDate(now),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TeacherInitialsAvatar(
                  name: widget.teacherName,
                  size: 44,
                  onTap: _openProfileTab,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // KPI Summary Row
            Row(
              children: [
                Expanded(
                  child: _DashboardStatCard(
                    value: '${classes.length}',
                    label: 'Created classes',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DashboardStatCard(
                    value: '$totalStudents',
                    label: 'Students enrolled',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Live Session Banner Card
            if (activeSession != null) ...[
              _LiveSessionHeroCard(
                session: activeSession,
                countdownText: attendanceState.formattedRemainingTime,
                onMonitorTap: () =>
                    _openMonitorSession(innerContext, activeSession),
              ),
              const SizedBox(height: 16),
            ] else ...[
              _IdleSessionBanner(
                onStartTap: () => _openStartSession(innerContext, classes),
              ),
              const SizedBox(height: 16),
            ],

            // Quick Actions Row
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _openCreateClassDialog,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.cardWhite,
                        foregroundColor: AppColors.brandBlue,
                        side: const BorderSide(color: AppColors.borderLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text(
                        'Create class',
                        style: TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _openStartSession(innerContext, classes),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_outlined, size: 20),
                      label: const Text(
                        'Start session',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Your classes preview
            SectionHeader(
              title: 'Your classes',
              actionLabel: 'View all',
              onActionTap: _openClassesTab,
            ),
            const SizedBox(height: 8),
            if (isClassesLoading && classes.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(color: AppColors.brandBlue),
                ),
              )
            else if (classes.isEmpty)
              _EmptyDashboardCard(
                icon: Icons.school_outlined,
                title: 'No classes created yet',
                subtitle:
                    'Tap "Create class" to set up a course and generate a student join code.',
              )
            else
              ...classes.take(2).map((course) {
                final isLiveCourse =
                    activeSession != null && activeSession.classId == course.id;
                return ClassCard(
                  classEntity: course,
                  liveStatusLabel:
                      isLiveCourse ? activeSession.mode.liveBadgeLabel : null,
                  onTap: () => Navigator.of(innerContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ClassDetailsPage(
                        classEntity: course,
                        attendanceCubit: innerContext
                            .read<AttendanceSessionCubit>(),
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 22),

            // Recent attendance summary
            SectionHeader(
              title: 'Recent attendance',
              actionLabel: 'History',
              onActionTap: _openSessionsTab,
            ),
            const SizedBox(height: 8),
            if (recentSession == null)
              const _EmptyDashboardCard(
                icon: Icons.history_toggle_off_rounded,
                title: 'No recent attendance sessions',
                subtitle:
                    'Once you complete a live session, summary metrics will appear here.',
              )
            else
              _RecentAttendanceCard(
                session: recentSession,
                onTap: () => _openMonitorSession(innerContext, recentSession),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  final String value;
  final String label;

  const _DashboardStatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveSessionHeroCard extends StatelessWidget {
  final AttendanceSession session;
  final String countdownText;
  final VoidCallback onMonitorTap;

  const _LiveSessionHeroCard({
    required this.session,
    required this.countdownText,
    required this.onMonitorTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.blueBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppColors.brandBlue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Live session',
                  style: TextStyle(
                    color: AppColors.brandBlue,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                countdownText,
                style: const TextStyle(
                  color: AppColors.brandBlue,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            session.className,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${session.courseCode} • ${session.mode.title}',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ends ${SessionFormatters.time12h(session.endsAt)} • ${session.allowedRadiusMeters}m radius',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const Icon(
                Icons.checklist_rounded,
                color: AppColors.brandBlue,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: onMonitorTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Monitor session',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdleSessionBanner extends StatelessWidget {
  final VoidCallback onStartTap;

  const _IdleSessionBanner({required this.onStartTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blueLight.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.blueBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.sensors_rounded,
              color: AppColors.brandBlue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No live session active',
                  style: TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Open a 2-minute punch-in or quiz window anytime.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onStartTap,
            child: const Text(
              'Launch',
              style: TextStyle(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentAttendanceCard extends StatelessWidget {
  final AttendanceSession session;
  final VoidCallback onTap;

  const _RecentAttendanceCard({required this.session, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                Expanded(
                  child: Text(
                    session.className,
                    style: const TextStyle(
                      color: AppColors.primaryNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                StatusPill.neutral(label: session.statusLabel),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${SessionFormatters.shortDayMonth(session.startedAt)} • ${session.mode.title}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '${session.presentCount} / ${session.effectiveDenominator}',
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 14),
                Flexible(
                  child: Text(
                    '${session.attendancePercent}% present',
                    style: const TextStyle(
                      color: AppColors.tealDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${session.presentCount} present • ${session.rejectedCount} rejected • ${session.absentCount} absent',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyDashboardCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Convenience helper for navigating directly to [AppRoutes.dashboard] as a teacher.
void openTeacherDashboard(BuildContext context, AuthUser user) {
  Navigator.of(context).pushNamedAndRemoveUntil(
    AppRoutes.dashboard,
    (_) => false,
    arguments: AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: user.effectiveName,
      role: UserRole.teacher,
    ),
  );
}
