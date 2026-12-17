import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/teacher_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../domain/entities/attendance_session.dart';
import '../state/attendance_session_cubit.dart';
import '../utils/attendance_cubit_resolver.dart';
import '../utils/session_formatters.dart';
import 'live_session_page.dart';
import 'start_session_page.dart';

/// Sessions tab (`Sessions` index 2): displays the active live session banner
/// (if running), allows starting a new session, and lists past attendance records.
class SessionHistoryPage extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final String? classFilterId;
  final AttendanceSessionCubit? attendanceCubit;

  const SessionHistoryPage({
    super.key,
    required this.teacherId,
    this.teacherName = 'Doctor',
    this.classFilterId,
    this.attendanceCubit,
  });

  @override
  State<SessionHistoryPage> createState() => _SessionHistoryPageState();
}

class _SessionHistoryPageState extends State<SessionHistoryPage> {
  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: widget.attendanceCubit,
      child: Builder(
        builder: (innerContext) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final cubit = innerContext.read<AttendanceSessionCubit>();
            if (!cubit.state.isLoading && cubit.state.sessions.isEmpty) {
              cubit.loadTeacherSessions(widget.teacherId);
            }
          });

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: TeacherBottomNavBar(
              currentIndex: 2,
              teacherId: widget.teacherId,
              teacherName: widget.teacherName,
            ),
            body: SafeArea(
              child: BlocBuilder<AttendanceSessionCubit, AttendanceSessionState>(
                builder: (context, state) {
                  final sessions = widget.classFilterId == null
                      ? state.sessions
                      : state.sessionsForClass(widget.classFilterId!);
                  final active = sessions.where((s) => s.isActive).firstOrNull;
                  final history = sessions.where((s) => !s.isActive).toList();

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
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
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Sessions',
                                    style: TextStyle(
                                      color: AppColors.primaryNavy,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.classFilterId == null
                                        ? 'Monitor live attendance and past records'
                                        : 'Session records for this course',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TeacherInitialsAvatar(name: widget.teacherName),
                          ],
                        ),
                        const SizedBox(height: 18),

                        if (active != null) ...[
                          _ActiveSessionBanner(
                            session: active,
                            countdownText: state.formattedRemainingTime,
                            onMonitorTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LiveSessionPage(
                                  sessionId: active.id,
                                  initialSession: active,
                                  teacherId: widget.teacherId,
                                  teacherName: widget.teacherName,
                                  attendanceCubit: context
                                      .read<AttendanceSessionCubit>(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => StartSessionPage(
                                  teacherId: widget.teacherId,
                                  teacherName: widget.teacherName,
                                  attendanceCubit: context
                                      .read<AttendanceSessionCubit>(),
                                ),
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brandBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_outlined),
                            label: const Text(
                              'Start session',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        const Text(
                          'Attendance history',
                          style: TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),

                        if (state.isLoading && sessions.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(
                                color: AppColors.brandBlue,
                              ),
                            ),
                          )
                        else if (history.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: const Text(
                              'No completed attendance sessions recorded yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13.5,
                              ),
                            ),
                          )
                        else
                          ...history.map(
                            (session) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _HistoryCard(
                                session: session,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => LiveSessionPage(
                                      sessionId: session.id,
                                      initialSession: session,
                                      teacherId: widget.teacherId,
                                      teacherName: widget.teacherName,
                                      attendanceCubit: context
                                          .read<AttendanceSessionCubit>(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ActiveSessionBanner extends StatelessWidget {
  final AttendanceSession session;
  final String countdownText;
  final VoidCallback onMonitorTap;

  const _ActiveSessionBanner({
    required this.session,
    required this.countdownText,
    required this.onMonitorTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.blueBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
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
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                countdownText,
                style: const TextStyle(
                  color: AppColors.brandBlue,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            session.className,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${session.courseCode} • ${session.mode.title}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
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
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final AttendanceSession session;
  final VoidCallback onTap;

  const _HistoryCard({required this.session, required this.onTap});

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
              '${SessionFormatters.shortDayMonth(session.startedAt)} • ${session.mode.title} • ${session.allowedRadiusMeters}m',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '${session.presentCount} / ${session.effectiveDenominator}',
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    '${session.attendancePercent}% present',
                    style: const TextStyle(
                      color: AppColors.tealDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
