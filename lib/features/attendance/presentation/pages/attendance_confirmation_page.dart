import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/attendance_session.dart';
import '../utils/session_formatters.dart';

/// Screen 14 - Attendance Confirmation (`Attendance confirmed`).
class AttendanceConfirmationPage extends StatelessWidget {
  final AttendanceSession session;
  final int distanceMeters;
  final DateTime acceptedAt;
  final int? quizScore;
  final int quizTotalQuestions;

  const AttendanceConfirmationPage({
    super.key,
    required this.session,
    required this.distanceMeters,
    required this.acceptedAt,
    this.quizScore,
    this.quizTotalQuestions = 5,
  });

  @override
  Widget build(BuildContext context) {
    final isQuiz = quizScore != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 20, 8),
              child: Row(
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '14 / STUDENT',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Attendance confirmed',
                          style: TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  children: [
                    // Green Checkmark Hero
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.tealSuccess.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppColors.tealDark,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 14),
                    StatusPill.success(label: 'Present'),
                    const SizedBox(height: 12),
                    const Text(
                      "You're all checked in.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isQuiz
                          ? 'Your quiz was submitted and your attendance was accepted by the server.'
                          : 'Your punch-in was verified and accepted by the server.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Receipt Summary Card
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
                          Text(
                            session.className,
                            style: const TextStyle(
                              color: AppColors.primaryNavy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${session.courseCode} · ${session.teacherName}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                          const Divider(height: 24, color: AppColors.borderLight),
                          const _ReceiptRow(
                            label: 'Attendance status',
                            value: 'Present · confirmed',
                            valueColor: AppColors.tealDark,
                          ),
                          if (isQuiz) ...[
                            const SizedBox(height: 10),
                            _ReceiptRow(
                              label: 'Quiz score',
                              value: '$quizScore / $quizTotalQuestions',
                            ),
                          ],
                          const SizedBox(height: 10),
                          const _ReceiptRow(
                            label: 'Submission',
                            value: 'Submitted successfully',
                          ),
                          const SizedBox(height: 10),
                          _ReceiptRow(
                            label: 'Validated distance',
                            value:
                                '${distanceMeters}m · within ${session.allowedRadiusMeters}m',
                          ),
                          const SizedBox(height: 10),
                          _ReceiptRow(
                            label: 'Accepted at',
                            value: SessionFormatters.timeWithSeconds12h(
                              acceptedAt,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _ReceiptRow(
                            label: 'Session',
                            value:
                                '${SessionFormatters.time12h(session.startedAt)} – ${SessionFormatters.time12h(session.endsAt)}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Green Info Callout
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.tealSuccess.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.tealDark,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Presence is not a perfect score',
                                  style: TextStyle(
                                    color: AppColors.tealDark,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Your enrollment, location, and on-time submission qualified you for attendance, not your quiz score.',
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
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text(
                          'Back to class',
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
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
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
              color: valueColor ?? AppColors.primaryNavy,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
