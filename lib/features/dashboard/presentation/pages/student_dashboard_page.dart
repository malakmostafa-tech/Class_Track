import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/student_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../attendance/attendance.dart';
import '../../../classes/domain/entities/class_entity.dart';
import '../../../classes/presentation/bloc/classes_cubit.dart';
import '../../../classes/presentation/bloc/classes_state.dart';
import '../../../classes/presentation/pages/student_class_details_page.dart';
import '../../../classes/presentation/widgets/join_class_dialog.dart';
import '../../../quiz/presentation/pages/quiz_briefing_page.dart';

/// Screen 09 - Student Dashboard (`Home` tab).
class StudentDashboardPage extends StatefulWidget {
  final String studentId;
  final String studentName;
  final List<ClassEntity> initialClasses;
  final AttendanceSessionCubit? attendanceCubit;
  final bool showBottomNav;

  const StudentDashboardPage({
    super.key,
    required this.studentId,
    this.studentName = 'Alex Rivera',
    this.initialClasses = const [],
    this.attendanceCubit,
    this.showBottomNav = true,
  });

  @override
  State<StudentDashboardPage> createState() => _StudentDashboardPageState();
}

class _StudentDashboardPageState extends State<StudentDashboardPage> {
  late List<ClassEntity> _enrolledClasses;

  @override
  void initState() {
    super.initState();
    _enrolledClasses = List.from(widget.initialClasses);
  }

  String _greetingPrefix(DateTime now) {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _openJoinDialog() {
    JoinClassDialog.show(
      context: context,
      onSubmit: (code) {
        try {
          context.read<ClassesCubit>().joinClassByCode(
            joinCode: code,
            studentId: widget.studentId,
          );
        } catch (_) {
          // Ignore if ClassesCubit is not mounted in an isolated test.
        }
      },
    );
  }

  void _openLiveSession(
    BuildContext innerContext,
    AttendanceSession session,
  ) {
    final cubit = innerContext.read<AttendanceSessionCubit>();
    if (session.mode == AttendanceMode.locationRestrictedQuiz) {
      Navigator.of(innerContext).push(
        MaterialPageRoute<void>(
          builder: (_) => QuizBriefingPage(
            session: session,
            studentId: widget.studentId,
            studentName: widget.studentName,
            attendanceCubit: cubit,
          ),
        ),
      );
    } else {
      Navigator.of(innerContext).push(
        MaterialPageRoute<void>(
          builder: (_) => LocationPunchInPage(
            session: session,
            studentId: widget.studentId,
            studentName: widget.studentName,
            attendanceCubit: cubit,
          ),
        ),
      );
    }
  }

  bool _hasClassesCubit(BuildContext context) {
    try {
      context.read<ClassesCubit>();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: widget.attendanceCubit,
      child: Builder(
        builder: (innerContext) {
          final bodyContent = BlocBuilder<
            AttendanceSessionCubit,
            AttendanceSessionState
          >(
            builder: (attContext, attState) => _buildBody(attContext, attState),
          );

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: widget.showBottomNav
                ? StudentBottomNavBar(
                    currentIndex: 0,
                    studentId: widget.studentId,
                    studentName: widget.studentName,
                  )
                : null,
            body: SafeArea(
              child: _hasClassesCubit(innerContext)
                  ? BlocListener<ClassesCubit, ClassesState>(
                      listener: (context, state) {
                        if (state is ClassJoinedSuccess) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Enrolled in "${state.joinedClass.name}" successfully!',
                              ),
                              backgroundColor: AppColors.tealDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          setState(() {
                            final idx = _enrolledClasses.indexWhere(
                              (c) => c.id == state.joinedClass.id,
                            );
                            if (idx >= 0) {
                              _enrolledClasses[idx] = state.joinedClass;
                            } else {
                              _enrolledClasses.add(state.joinedClass);
                            }
                          });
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
                      child: bodyContent,
                    )
                  : bodyContent,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext innerContext,
    AttendanceSessionState attState,
  ) {
    final now = DateTime.now();
    final firstName = TeacherInitialsAvatar.firstName(widget.studentName);
    final activeSession = attState.activeSession;
    final recentSessions = attState.historySessions.take(2).toList();

    return SingleChildScrollView(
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
                      '09 / STUDENT',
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
                    const Text(
                      'Northbridge University · Fall 2026',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              TeacherInitialsAvatar(
                name: widget.studentName,
                size: 44,
                onTap: () => StudentBottomNavBar.navigateToTab(
                  context,
                  index: 3,
                  studentId: widget.studentId,
                  studentName: widget.studentName,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Happening now section
          SectionHeader(
            title: 'Happening now',
            actionLabel: activeSession != null ? '1 active' : '0 active',
            onActionTap: activeSession != null
                ? () => _openLiveSession(innerContext, activeSession)
                : null,
          ),
          const SizedBox(height: 10),
          if (activeSession != null)
            _StudentLiveSessionCard(
              session: activeSession,
              countdownText: attState.formattedRemainingTime,
              onOpenTap: () => _openLiveSession(innerContext, activeSession),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.sensors_off_rounded,
                    color: AppColors.textMuted,
                    size: 24,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No active sessions right now',
                          style: TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Active sessions appear here when your instructor opens check-in.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'All your active sessions appear here, wherever you are. Location is verified when you submit.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),

          // Action Row: + Join class & My attendance
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: _openJoinDialog,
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
                      'Join class',
                      style: TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () => StudentBottomNavBar.navigateToTab(
                      context,
                      index: 2,
                      studentId: widget.studentId,
                      studentName: widget.studentName,
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.cardWhite,
                      foregroundColor: AppColors.brandBlue,
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.fact_check_outlined, size: 19),
                    label: const Text(
                      'My attendance',
                      style: TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Your classes section
          SectionHeader(
            title: 'Your classes',
            actionLabel: 'View all · ${_enrolledClasses.length}',
            onActionTap: () => StudentBottomNavBar.navigateToTab(
              context,
              index: 1,
              studentId: widget.studentId,
              studentName: widget.studentName,
            ),
          ),
          const SizedBox(height: 8),
          if (_enrolledClasses.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Text(
                'No enrolled classes yet. Tap "Join class" and enter your course code.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            )
          else
            ..._enrolledClasses.take(2).map((course) {
              final isLive =
                  activeSession != null && activeSession.classId == course.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _StudentClassPreviewCard(
                  course: course,
                  liveStatusLabel:
                      isLive ? activeSession.mode.liveBadgeLabel : null,
                  onTap: () => Navigator.of(innerContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StudentClassDetailsPage(
                        classEntity: course,
                        studentId: widget.studentId,
                        studentName: widget.studentName,
                        attendanceCubit: innerContext
                            .read<AttendanceSessionCubit>(),
                      ),
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 20),

          // Recent records section
          SectionHeader(
            title: 'Recent records',
            actionLabel: 'View all',
            onActionTap: () => StudentBottomNavBar.navigateToTab(
              context,
              index: 2,
              studentId: widget.studentId,
              studentName: widget.studentName,
            ),
          ),
          const SizedBox(height: 8),
          if (recentSessions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Text(
                'No attendance records yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            )
          else
            ...recentSessions.map(
              (session) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecentRecordCard(
                  session: session,
                  studentId: widget.studentId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentLiveSessionCard extends StatelessWidget {
  final AttendanceSession session;
  final String countdownText;
  final VoidCallback onOpenTap;

  const _StudentLiveSessionCard({
    required this.session,
    required this.countdownText,
    required this.onOpenTap,
  });

  @override
  Widget build(BuildContext context) {
    final isQuiz = session.mode == AttendanceMode.locationRestrictedQuiz;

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
          const SizedBox(height: 10),
          Text(
            session.className,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${session.courseCode} · ${session.mode.title}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            'Ends ${SessionFormatters.time12h(session.endsAt)} · ${session.allowedRadiusMeters}m radius',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: onOpenTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isQuiz ? 'Open quiz session' : 'Punch in',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentClassPreviewCard extends StatelessWidget {
  final ClassEntity course;
  final String? liveStatusLabel;
  final VoidCallback onTap;

  const _StudentClassPreviewCard({
    required this.course,
    this.liveStatusLabel,
    required this.onTap,
  });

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
                StatusPill.blue(label: course.courseCode),
                const Spacer(),
                if (liveStatusLabel != null)
                  StatusPill.success(label: liveStatusLabel!)
                else
                  StatusPill.neutral(label: 'Enrolled'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              course.name,
              style: const TextStyle(
                color: AppColors.primaryNavy,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${course.teacherName} · ${course.studentCount} students',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentRecordCard extends StatelessWidget {
  final AttendanceSession session;
  final String studentId;

  const _RecentRecordCard({required this.session, required this.studentId});

  @override
  Widget build(BuildContext context) {
    final record = session.studentRecords
        .where((r) => r.studentId == studentId)
        .firstOrNull;
    final status = record?.status ?? AttendanceRecordStatus.present;
    final isPresent = status == AttendanceRecordStatus.present;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.className,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${SessionFormatters.shortDayMonth(session.startedAt)} · ${session.mode.shortLabel}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          isPresent
              ? StatusPill.success(label: 'Present')
              : StatusPill.neutral(label: status.label),
        ],
      ),
    );
  }
}
