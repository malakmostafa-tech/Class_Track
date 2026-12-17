import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/teacher_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/domain/models/user_role.dart';
import '../../domain/entities/attendance_mode.dart';
import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../state/attendance_session_cubit.dart';
import '../utils/attendance_cubit_resolver.dart';
import '../utils/session_formatters.dart';

/// Screen 08 - Live Session monitor and results page.
///
/// Displays the dark navy countdown hero card, active session configuration,
/// 3-column metrics (`Present`, `Rejected`, `Pending`/`Absent`), per-student
/// submission/quiz results, policy guidance, and records action.
class LiveSessionPage extends StatefulWidget {
  final String? sessionId;
  final AttendanceSession? initialSession;
  final String teacherId;
  final String teacherName;
  final AttendanceSessionCubit? attendanceCubit;
  final bool showBottomNav;

  const LiveSessionPage({
    super.key,
    this.sessionId,
    this.initialSession,
    required this.teacherId,
    this.teacherName = 'Doctor',
    this.attendanceCubit,
    this.showBottomNav = true,
  });

  @override
  State<LiveSessionPage> createState() => _LiveSessionPageState();
}

class _LiveSessionPageState extends State<LiveSessionPage> {
  AttendanceRecordStatus? _statusFilter;

  AttendanceSession? _resolveSession(AttendanceSessionState state) {
    if (widget.sessionId != null) {
      final match = state.sessions
          .where((s) => s.id == widget.sessionId)
          .firstOrNull;
      if (match != null) return match;
    }
    if (state.activeSession != null && widget.sessionId == null) {
      return state.activeSession;
    }
    return widget.initialSession ?? state.activeSession ?? state.sessions.firstOrNull;
  }

  Future<void> _handleEndSession(
    BuildContext innerContext,
    AttendanceSession session,
  ) async {
    final closed = await innerContext
        .read<AttendanceSessionCubit>()
        .closeSession(session.id);

    if (!mounted || closed == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Session closed. Pending students marked absent.'),
        backgroundColor: AppColors.primaryNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openAttendanceRecords() {
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.sessionHistory,
      arguments: AuthUser(
        uid: widget.teacherId,
        email: '',
        displayName: widget.teacherName,
        role: UserRole.teacher,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: widget.attendanceCubit,
      child: BlocBuilder<AttendanceSessionCubit, AttendanceSessionState>(
        builder: (innerContext, state) {
          final session = _resolveSession(state);

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: widget.showBottomNav
                ? TeacherBottomNavBar(
                    currentIndex: 2,
                    teacherId: widget.teacherId,
                    teacherName: widget.teacherName,
                  )
                : null,
            body: SafeArea(
              child: session == null
                  ? _buildEmptySessionView(innerContext)
                  : _buildSessionMonitorBody(innerContext, state, session),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptySessionView(BuildContext context) {
    return Column(
      children: [
        _buildTopBar(
          context,
          title: 'Live session',
          subtitle: 'No session selected',
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timer_off_outlined,
                    size: 56,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No active live session',
                    style: TextStyle(
                      color: AppColors.primaryNavy,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Start an attendance session from any class to monitor student check-ins in real time.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _openAttendanceRecords,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandBlue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('View attendance records'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionMonitorBody(
    BuildContext context,
    AttendanceSessionState state,
    AttendanceSession session,
  ) {
    final countdownText = session.isActive
        ? (state.activeSession?.id == session.id
              ? state.formattedRemainingTime
              : session.formattedRemainingAt(DateTime.now()))
        : '00:00';

    final filteredRecords = _statusFilter == null
        ? session.studentRecords
        : session.studentRecords
            .where((r) => r.status == _statusFilter)
            .toList();

    return Column(
      children: [
        _buildTopBar(
          context,
          title: session.isActive ? 'Live session' : 'Session results',
          subtitle: '${session.courseCode} • ${session.className}',
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroCountdownCard(session, countdownText),
                const SizedBox(height: 14),

                _buildSessionInfoCard(context, session, state.isSubmitting),
                const SizedBox(height: 14),

                _buildMetricsRow(session),
                const SizedBox(height: 20),

                SectionHeader(
                  title: 'Student results',
                  actionLabel: '${session.presentCount} accepted',
                  onActionTap: () {
                    setState(() {
                      _statusFilter =
                          _statusFilter == AttendanceRecordStatus.present
                              ? null
                              : AttendanceRecordStatus.present;
                    });
                  },
                ),
                const SizedBox(height: 10),

                _buildStudentResultsList(session, filteredRecords),
                const SizedBox(height: 16),

                _buildPolicyBanner(session),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _openAttendanceRecords,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.cardWhite,
                      foregroundColor: AppColors.brandBlue,
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'View attendance records',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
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
            onPressed: () {
              final nav = Navigator.of(context);
              if (nav.canPop()) {
                nav.pop();
              } else {
                TeacherBottomNavBar.navigateToTab(
                  context,
                  index: 0,
                  teacherId: widget.teacherId,
                  teacherName: widget.teacherName,
                );
              }
            },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '08 / TEACHER',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
    );
  }

  Widget _buildHeroCountdownCard(
    AttendanceSession session,
    String countdownText,
  ) {
    final windowText = SessionFormatters.sessionWindowSummary(
      session.startedAt,
      session.endsAt,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.primaryNavy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            session.isActive
                ? 'SESSION TIME REMAINING'
                : 'SESSION ${session.statusLabel.toUpperCase()}',
            style: const TextStyle(
              color: Color(0xFF93C5FD),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            countdownText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            windowText,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionInfoCard(
    BuildContext context,
    AttendanceSession session,
    bool isSubmitting,
  ) {
    final statusPill = session.isActive
        ? StatusPill.blue(label: 'Active')
        : StatusPill.neutral(label: session.statusLabel);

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
              Expanded(
                child: Text(
                  session.mode.title,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              statusPill,
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Radius / class size',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  '${session.allowedRadiusMeters}m / ${session.effectiveDenominator} students',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Teacher location captured • ${session.room}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          if (session.isActive) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () => _handleEndSession(context, session),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.errorLight, width: 1.5),
                  backgroundColor: AppColors.errorLight.withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.stop_circle_outlined, size: 18),
                label: const Text(
                  'End session now',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricsRow(AttendanceSession session) {
    final thirdStatus = session.isActive
        ? AttendanceRecordStatus.pending
        : AttendanceRecordStatus.absent;

    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            count: session.presentCount,
            label: 'Present',
            color: AppColors.tealDark,
            selected: _statusFilter == AttendanceRecordStatus.present,
            onTap: () => setState(() {
              _statusFilter = _statusFilter == AttendanceRecordStatus.present
                  ? null
                  : AttendanceRecordStatus.present;
            }),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            count: session.rejectedCount,
            label: 'Rejected',
            color: AppColors.error,
            selected: _statusFilter == AttendanceRecordStatus.rejected,
            onTap: () => setState(() {
              _statusFilter = _statusFilter == AttendanceRecordStatus.rejected
                  ? null
                  : AttendanceRecordStatus.rejected;
            }),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            count: session.pendingOrAbsentCount,
            label: session.isActive ? 'Pending' : 'Absent',
            color: AppColors.textMuted,
            selected: _statusFilter == thirdStatus,
            onTap: () => setState(() {
              _statusFilter = _statusFilter == thirdStatus ? null : thirdStatus;
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentResultsList(
    AttendanceSession session,
    List<StudentAttendanceRecord> records,
  ) {
    if (records.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Text(
          _statusFilter == null
              ? 'No enrolled students yet. Share the class join code so students can check in.'
              : 'No ${_statusFilter!.label.toLowerCase()} records in this session.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: List.generate(records.length, (index) {
          final record = records[index];
          return Column(
            children: [
              _StudentResultTile(session: session, record: record),
              if (index < records.length - 1)
                const Divider(height: 1, color: AppColors.borderLight),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildPolicyBanner(AttendanceSession session) {
    final isQuiz = session.mode == AttendanceMode.locationRestrictedQuiz;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              color: AppColors.textMuted,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isQuiz
                      ? "Scores don't determine attendance"
                      : 'Location verification rules',
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Present requires enrollment, an in-radius submission and server acceptance before expiry. Pending students become Absent when closed.',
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
    );
  }
}

class _MetricTile extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _MetricTile({
    required this.count,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.brandBlue : AppColors.borderLight,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentResultTile extends StatelessWidget {
  final AttendanceSession session;
  final StudentAttendanceRecord record;

  const _StudentResultTile({required this.session, required this.record});

  @override
  Widget build(BuildContext context) {
    final pill = switch (record.status) {
      AttendanceRecordStatus.present => StatusPill.success(label: 'Present'),
      AttendanceRecordStatus.rejected => StatusPill.error(label: 'Rejected'),
      AttendanceRecordStatus.pending => StatusPill.neutral(label: 'Pending'),
      AttendanceRecordStatus.absent => StatusPill.neutral(label: 'Absent'),
    };

    final timeAndDistance = record.submittedAt != null
        ? '${SessionFormatters.timeWithSeconds12h(record.submittedAt!)}'
              '${record.distanceMeters != null ? ' • ${record.distanceMeters}m from teacher' : ''}'
        : 'No record yet • distance not checked';

    final detailLine = _buildDetailLine();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.studentName,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              pill,
            ],
          ),
          const SizedBox(height: 4),
          Text(
            timeAndDistance,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          Text(
            detailLine,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  String _buildDetailLine() {
    final isQuiz = session.mode == AttendanceMode.locationRestrictedQuiz;
    if (isQuiz) {
      final scoreText = record.quizScore != null
          ? '${record.quizScore}/${record.quizTotalQuestions}'
          : '—/${record.quizTotalQuestions}';
      if (record.status == AttendanceRecordStatus.present &&
          record.submittedAt != null) {
        return '$scoreText • Submitted at ${SessionFormatters.timeWithSeconds12h(record.submittedAt!)}';
      }
      if (record.status == AttendanceRecordStatus.rejected) {
        return '$scoreText • Submitted • ${record.note ?? 'Outside ${session.allowedRadiusMeters}m radius'}';
      }
      if (record.status == AttendanceRecordStatus.pending) {
        return '$scoreText • Not submitted • pending until ${SessionFormatters.time12h(session.endsAt)}';
      }
      return '$scoreText • Not submitted • marked Absent';
    }

    if (record.note != null && record.note!.isNotEmpty) {
      return record.note!;
    }
    return switch (record.status) {
      AttendanceRecordStatus.present => 'Location verified within radius',
      AttendanceRecordStatus.rejected =>
        'Outside ${session.allowedRadiusMeters}m radius',
      AttendanceRecordStatus.pending =>
        'Awaiting check-in until ${SessionFormatters.time12h(session.endsAt)}',
      AttendanceRecordStatus.absent => 'Did not punch in before session ended',
    };
  }
}
