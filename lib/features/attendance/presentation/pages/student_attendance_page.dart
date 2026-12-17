import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/student_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../quiz/presentation/pages/quiz_briefing_page.dart';
import '../../domain/entities/attendance_mode.dart';
import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../state/attendance_session_cubit.dart';
import '../utils/attendance_cubit_resolver.dart';
import '../utils/session_formatters.dart';
import 'location_punch_in_page.dart';

/// Student's Attendance tab (`Attendance` index 2): displays active live
/// sessions available to join and past attendance records.
class StudentAttendancePage extends StatelessWidget {
  final String studentId;
  final String studentName;
  final AttendanceSessionCubit? attendanceCubit;
  final bool showBottomNav;

  const StudentAttendancePage({
    super.key,
    required this.studentId,
    this.studentName = 'Alex Rivera',
    this.attendanceCubit,
    this.showBottomNav = true,
  });

  void _openLiveSession(BuildContext context, AttendanceSession session) {
    final cubit = context.read<AttendanceSessionCubit>();
    if (session.mode == AttendanceMode.locationRestrictedQuiz) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuizBriefingPage(
            session: session,
            studentId: studentId,
            studentName: studentName,
            attendanceCubit: cubit,
          ),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LocationPunchInPage(
            session: session,
            studentId: studentId,
            studentName: studentName,
            attendanceCubit: cubit,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: attendanceCubit,
      child: BlocBuilder<AttendanceSessionCubit, AttendanceSessionState>(
        builder: (innerContext, attState) {
          final active = attState.activeSession;
          final history = attState.historySessions;

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: showBottomNav
                ? StudentBottomNavBar(
                    currentIndex: 2,
                    studentId: studentId,
                    studentName: studentName,
                  )
                : null,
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
                                'ATTENDANCE',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'My attendance',
                                style: TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Live check-ins and past session records',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TeacherInitialsAvatar(name: studentName, size: 42),
                      ],
                    ),
                    const SizedBox(height: 18),

                    if (active != null) ...[
                      Container(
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
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  attState.formattedRemainingTime,
                                  style: const TextStyle(
                                    color: AppColors.brandBlue,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              active.className,
                              style: const TextStyle(
                                color: AppColors.primaryNavy,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${active.courseCode} · ${active.mode.title}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton(
                                onPressed: () =>
                                    _openLiveSession(innerContext, active),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.brandBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  active.mode ==
                                          AttendanceMode.locationRestrictedQuiz
                                      ? 'Open quiz session'
                                      : 'Punch in',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    const Text(
                      'Attendance records',
                      style: TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (history.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: const Text(
                          'No attendance records yet. Join a class and check in when your teacher opens a session.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      ...history.map((session) {
                        final record = session.studentRecords
                            .where((r) => r.studentId == studentId)
                            .firstOrNull;
                        final status =
                            record?.status ?? AttendanceRecordStatus.present;
                        final isPresent =
                            status == AttendanceRecordStatus.present;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
