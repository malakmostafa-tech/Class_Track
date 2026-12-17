import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/student_bottom_nav_bar.dart';
import '../../../attendance/attendance.dart';
import '../../../quiz/presentation/pages/quiz_briefing_page.dart';
import '../../domain/entities/class_entity.dart';

/// Screen 10 - Student Class Details (`Data Structures`).
class StudentClassDetailsPage extends StatelessWidget {
  final ClassEntity classEntity;
  final String studentId;
  final String studentName;
  final AttendanceSessionCubit? attendanceCubit;
  final bool showBottomNav;

  const StudentClassDetailsPage({
    super.key,
    required this.classEntity,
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
    final term = classEntity.term.trim().isNotEmpty
        ? classEntity.term
        : 'Fall 2026';

    return EnsureAttendanceCubit(
      explicitCubit: attendanceCubit,
      child: BlocBuilder<AttendanceSessionCubit, AttendanceSessionState>(
        builder: (innerContext, attState) {
          final activeSession =
              attState.activeSession?.classId == classEntity.id &&
                      (attState.activeSession?.isActive ?? false)
                  ? attState.activeSession
                  : null;
          final classHistory = attState
              .sessionsForClass(classEntity.id)
              .where((s) => !s.isActive)
              .toList();

          return Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: showBottomNav
                ? StudentBottomNavBar(
                    currentIndex: 1,
                    studentId: studentId,
                    studentName: studentName,
                  )
                : null,
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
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
                          onPressed: () => Navigator.of(innerContext).pop(),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '10 / STUDENT',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                classEntity.name,
                                style: const TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${classEntity.courseCode} · $term',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill.success(label: 'Enrolled'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Course Metadata Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Column(
                              children: [
                                const _DetailMetaRow(
                                  label: 'University',
                                  value: 'Northbridge University',
                                ),
                                const SizedBox(height: 10),
                                _DetailMetaRow(
                                  label: 'Instructor',
                                  value: classEntity.teacherName,
                                ),
                                if (classEntity.schedule.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  _DetailMetaRow(
                                    label: 'Schedule',
                                    value: classEntity.schedule,
                                  ),
                                ],
                                if (classEntity.room.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  _DetailMetaRow(
                                    label: 'Room',
                                    value: classEntity.room,
                                  ),
                                ],
                                const Divider(
                                  height: 22,
                                  color: AppColors.borderLight,
                                ),
                                const _DetailMetaRow(
                                  label: 'Your attendance',
                                  value: '9 / 10 sessions · 90%',
                                  highlight: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Active Live Session Banner (if running)
                          if (activeSession != null) ...[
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
                                    activeSession.mode.title,
                                    style: const TextStyle(
                                      color: AppColors.primaryNavy,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 44,
                                    child: ElevatedButton(
                                      onPressed: () => _openLiveSession(
                                        innerContext,
                                        activeSession,
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.brandBlue,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        activeSession.mode ==
                                                AttendanceMode
                                                    .locationRestrictedQuiz
                                            ? 'View quiz session'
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

                          // Your attendance history
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Your attendance history',
                                  style: TextStyle(
                                    color: AppColors.primaryNavy,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              StatusPill.blue(label: term),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (classHistory.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.borderLight,
                                ),
                              ),
                              child: const Text(
                                'No past attendance sessions recorded for this class yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          else
                            ...classHistory.map((session) {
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
                                    border: Border.all(
                                      color: AppColors.borderLight,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${SessionFormatters.shortDayMonth(session.startedAt)} · ${session.mode.title}',
                                              style: const TextStyle(
                                                color: AppColors.primaryNavy,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              record?.distanceMeters != null
                                                  ? '${SessionFormatters.time12h(session.startedAt)} · ${record!.distanceMeters}m'
                                                  : SessionFormatters.time12h(
                                                      session.startedAt,
                                                    ),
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
                                          : StatusPill.neutral(
                                              label: status.label,
                                            ),
                                    ],
                                  ),
                                ),
                              );
                            }),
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
                                  child: Text(
                                    'One class, one history. Records shown here are scoped to this course.',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
}

class _DetailMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _DetailMetaRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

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
            style: TextStyle(
              color: highlight ? AppColors.tealDark : AppColors.primaryNavy,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
