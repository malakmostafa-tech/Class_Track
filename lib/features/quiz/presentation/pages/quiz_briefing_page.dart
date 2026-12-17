import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../attendance/attendance.dart';
import 'active_quiz_page.dart';

/// Screen 12 - Quiz Pre-Start Briefing (`Ready for your quiz?`).
class QuizBriefingPage extends StatelessWidget {
  final AttendanceSession session;
  final String studentId;
  final String studentName;
  final int distanceMeters;
  final AttendanceSessionCubit? attendanceCubit;

  const QuizBriefingPage({
    super.key,
    required this.session,
    required this.studentId,
    this.studentName = 'Alex Rivera',
    this.distanceMeters = 24,
    this.attendanceCubit,
  });

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: attendanceCubit,
      child: BlocBuilder<AttendanceSessionCubit, AttendanceSessionState>(
        builder: (innerContext, attState) {
          final countdownText = attState.activeSession?.id == session.id
              ? attState.formattedRemainingTime
              : session.formattedRemainingAt(DateTime.now());
          final windowText = SessionFormatters.sessionWindowSummary(
            session.startedAt,
            session.endsAt,
          );

          return Scaffold(
            backgroundColor: AppColors.background,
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
                                '12 / STUDENT',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Ready for your quiz?',
                                style: TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${session.courseCode} · ${session.className}',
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
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dark Navy Countdown Hero
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 22,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryNavy,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'SESSION TIME REMAINING',
                                  style: TextStyle(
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
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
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
                          ),
                          const SizedBox(height: 14),

                          // Quiz Info Card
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
                                StatusPill.blue(
                                  label: 'Native in-app quiz',
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '${session.className} check-in',
                                  style: const TextStyle(
                                    color: AppColors.primaryNavy,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'A quick classroom quiz. Answer five questions, then submit to verify attendance.',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const Divider(
                                  height: 22,
                                  color: AppColors.borderLight,
                                ),
                                _BriefingRow(
                                  label: 'Teacher',
                                  value: session.teacherName,
                                ),
                                const SizedBox(height: 8),
                                const _BriefingRow(
                                  label: 'Format',
                                  value: '5 questions · single choice',
                                ),
                                const SizedBox(height: 8),
                                _BriefingRow(
                                  label: 'Session window',
                                  value:
                                      '${SessionFormatters.time12h(session.startedAt)} – ${SessionFormatters.time12h(session.endsAt)}',
                                ),
                                const SizedBox(height: 8),
                                _BriefingRow(
                                  label: 'Allowed radius',
                                  value: '${session.allowedRadiusMeters}m',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Amber Warning Callout
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.warning.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  color: AppColors.warning,
                                  size: 19,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'The session clock is already ticking',
                                        style: TextStyle(
                                          color: AppColors.warning,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Submit your answers before the 2-minute window closes.',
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
                          const SizedBox(height: 14),

                          // Qualification Checklist Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'What qualifies you as Present',
                                  style: TextStyle(
                                    color: AppColors.primaryNavy,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 12),
                                _ChecklistItem(
                                  text: 'Official enrollment in this class',
                                ),
                                SizedBox(height: 8),
                                _ChecklistItem(
                                  text: 'Location verification on submit',
                                ),
                                SizedBox(height: 8),
                                _ChecklistItem(
                                  text: 'Submitting before session expiry',
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'A perfect score is not required.',
                                  style: TextStyle(
                                    color: AppColors.tealDark,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Green Location Readiness Pill
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tealLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.tealSuccess.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.my_location_rounded,
                                  color: AppColors.tealDark,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Location ready · ${distanceMeters}m away',
                                    style: const TextStyle(
                                      color: AppColors.tealDark,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Begin Quiz CTA
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.of(innerContext).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ActiveQuizPage(
                                    session: session,
                                    studentId: studentId,
                                    studentName: studentName,
                                    distanceMeters: distanceMeters,
                                    attendanceCubit: innerContext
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
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: Text(
                                'Begin quiz · $countdownText left',
                                style: const TextStyle(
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
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BriefingRow extends StatelessWidget {
  final String label;
  final String value;

  const _BriefingRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  final String text;

  const _ChecklistItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.tealDark,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
