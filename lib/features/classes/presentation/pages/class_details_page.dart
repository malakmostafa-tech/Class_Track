import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/teacher_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../attendance/attendance.dart';
import '../../domain/entities/class_entity.dart';

/// Screen 06 - Class Details view displaying course metadata, class join code,
/// `Start attendance session` primary action, `Students` preview with `View all`,
/// and `Session history` preview with `See all`.
class ClassDetailsPage extends StatefulWidget {
  final ClassEntity classEntity;
  final AttendanceSessionCubit? attendanceCubit;
  final bool showBottomNav;

  const ClassDetailsPage({
    super.key,
    required this.classEntity,
    this.attendanceCubit,
    this.showBottomNav = true,
  });

  @override
  State<ClassDetailsPage> createState() => _ClassDetailsPageState();
}

class _ClassDetailsPageState extends State<ClassDetailsPage> {
  bool _showAllStudents = false;

  void _copyJoinCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: widget.classEntity.joinCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Join code "${widget.classEntity.joinCode}" copied to clipboard!',
        ),
        backgroundColor: AppColors.brandBlue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openStartSession(BuildContext innerContext) {
    if (!widget.classEntity.isActive) {
      ScaffoldMessenger.of(innerContext).showSnackBar(
        const SnackBar(
          content: Text('Closed classes cannot start new attendance sessions.'),
          backgroundColor: AppColors.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.of(innerContext).push(
      MaterialPageRoute<void>(
        builder: (_) => StartSessionPage(
          teacherId: widget.classEntity.teacherId,
          teacherName: widget.classEntity.teacherName,
          initialClass: widget.classEntity,
          attendanceCubit: innerContext.read<AttendanceSessionCubit>(),
        ),
      ),
    );
  }

  void _openSessionDetails(
    BuildContext innerContext,
    AttendanceSession session,
  ) {
    Navigator.of(innerContext).push(
      MaterialPageRoute<void>(
        builder: (_) => LiveSessionPage(
          sessionId: session.id,
          initialSession: session,
          teacherId: widget.classEntity.teacherId,
          teacherName: widget.classEntity.teacherName,
          attendanceCubit: innerContext.read<AttendanceSessionCubit>(),
          showBottomNav: widget.showBottomNav,
        ),
      ),
    );
  }

  void _openAllSessionsForClass(BuildContext innerContext) {
    Navigator.of(innerContext).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionHistoryPage(
          teacherId: widget.classEntity.teacherId,
          teacherName: widget.classEntity.teacherName,
          classFilterId: widget.classEntity.id,
          attendanceCubit: innerContext.read<AttendanceSessionCubit>(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: widget.attendanceCubit,
      child: Builder(
        builder: (innerContext) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final cubit = innerContext.read<AttendanceSessionCubit>();
            if (!cubit.state.isLoading && cubit.state.sessions.isEmpty) {
              cubit.loadTeacherSessions(widget.classEntity.teacherId);
            }
          });

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: widget.showBottomNav
                ? TeacherBottomNavBar(
                    currentIndex: 1,
                    teacherId: widget.classEntity.teacherId,
                    teacherName: widget.classEntity.teacherName,
                  )
                : null,
            body: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(innerContext),
                  Expanded(
                    child: BlocBuilder<
                      AttendanceSessionCubit,
                      AttendanceSessionState
                    >(
                      builder: (attContext, attState) {
                        final classSessions = attState.sessionsForClass(
                          widget.classEntity.id,
                        );
                        return SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildMetadataCard(),
                              const SizedBox(height: 16),

                              _buildJoinCodeCard(attContext),
                              const SizedBox(height: 16),

                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _openStartSession(attContext),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brandBlue,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.play_arrow_outlined,
                                    size: 22,
                                  ),
                                  label: const Text(
                                    'Start attendance session',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Enrolled students preview
                              SectionHeader(
                                title:
                                    'Students • ${widget.classEntity.studentCount}',
                                actionLabel:
                                    widget.classEntity.studentCount > 3
                                    ? (_showAllStudents
                                          ? 'Show less'
                                          : 'View all')
                                    : null,
                                onActionTap:
                                    widget.classEntity.studentCount > 3
                                    ? () => setState(() {
                                        _showAllStudents = !_showAllStudents;
                                      })
                                    : null,
                              ),
                              const SizedBox(height: 10),
                              _buildStudentsPreview(),
                              const SizedBox(height: 24),

                              // Session history preview
                              SectionHeader(
                                title: 'Session history',
                                actionLabel: classSessions.isNotEmpty
                                    ? 'See all'
                                    : null,
                                onActionTap: classSessions.isNotEmpty
                                    ? () => _openAllSessionsForClass(attContext)
                                    : null,
                              ),
                              const SizedBox(height: 10),
                              _buildSessionHistoryPreview(
                                attContext,
                                classSessions,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final term = widget.classEntity.term.trim().isNotEmpty
        ? widget.classEntity.term
        : 'Current Term';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.primaryNavy,
            ),
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '06 / TEACHER',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.classEntity.name,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.classEntity.courseCode} • $term',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataCard() {
    final c = widget.classEntity;
    return Container(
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
              StatusPill.blue(label: '${c.studentCount} enrolled'),
              const Spacer(),
              c.isActive
                  ? StatusPill.success(label: 'Active')
                  : StatusPill.neutral(label: 'Closed'),
            ],
          ),
          const SizedBox(height: 16),
          _MetaRow(label: 'Teacher', value: c.teacherName),
          const SizedBox(height: 10),
          const _MetaRow(label: 'University', value: 'Northbridge'),
          if (c.schedule.isNotEmpty) ...[
            const SizedBox(height: 10),
            _MetaRow(label: 'Schedule', value: c.schedule),
          ],
          if (c.room.isNotEmpty) ...[
            const SizedBox(height: 10),
            _MetaRow(label: 'Room', value: c.room),
          ],
          if (c.description.isNotEmpty) ...[
            const Divider(height: 22, color: AppColors.borderLight),
            Text(
              c.description,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJoinCodeCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.blueBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CLASS JOIN CODE',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  widget.classEntity.joinCode,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _copyJoinCode(context),
                tooltip: 'Copy join code',
                icon: const Icon(
                  Icons.copy_rounded,
                  color: AppColors.brandBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Share this code with your students to enroll.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentsPreview() {
    final ids = widget.classEntity.enrolledStudentIds;
    if (ids.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: const Text(
          'No students enrolled yet. Share your join code to allow enrollment.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    final visibleIds = _showAllStudents ? ids : ids.take(3).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: List.generate(visibleIds.length, (index) {
          final studentId = visibleIds[index];
          final display = InMemoryAttendanceRemoteDataSource.resolveStudentDisplay(
            studentId,
          );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            display.name,
                            style: const TextStyle(
                              color: AppColors.primaryNavy,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            display.code,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusPill.neutral(label: 'Enrolled'),
                  ],
                ),
              ),
              if (index < visibleIds.length - 1)
                const Divider(height: 1, color: AppColors.borderLight),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildSessionHistoryPreview(
    BuildContext context,
    List<AttendanceSession> sessions,
  ) {
    if (sessions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: const Text(
          'No attendance sessions recorded for this class yet.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    final visible = sessions.take(2).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: List.generate(visible.length, (index) {
          final session = visible[index];
          final dateTimeTitle =
              '${SessionFormatters.shortDayMonth(session.startedAt)} • ${SessionFormatters.time12h(session.startedAt)}';
          final summarySubtitle =
              '${session.mode.shortLabel} • ${session.presentCount} present / ${session.effectiveDenominator} • ${session.allowedRadiusMeters}m';

          return Column(
            children: [
              InkWell(
                onTap: () => _openSessionDetails(context, session),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dateTimeTitle,
                              style: const TextStyle(
                                color: AppColors.primaryNavy,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          session.isActive
                              ? StatusPill.blue(label: 'Active')
                              : StatusPill.neutral(label: session.statusLabel),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summarySubtitle,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (index < visible.length - 1)
                const Divider(height: 1, color: AppColors.borderLight),
            ],
          );
        }),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13.5,
            ),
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
