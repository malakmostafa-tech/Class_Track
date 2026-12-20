import '../../../quiz/domain/entities/quiz_question.dart';
import 'attendance_mode.dart';
import 'student_attendance_record.dart';

/// Represents a live or completed attendance session for a university class.
class AttendanceSession {
  final String id;
  final String classId;
  final String courseCode;
  final String className;
  final String room;
  final String teacherId;
  final String teacherName;
  final AttendanceMode mode;
  final int allowedRadiusMeters;
  final int durationSeconds;
  final DateTime startedAt;
  final DateTime endsAt;
  final DateTime? endedAt;
  final int totalEnrolledCount;
  final int quizQuestionCount;
  final int gpsAccuracyMeters;
  final double teacherLat;
  final double teacherLng;
  final bool isActive;
  final List<StudentAttendanceRecord> studentRecords;
  final List<QuizQuestion> quizQuestions;

  const AttendanceSession({
    required this.id,
    required this.classId,
    required this.courseCode,
    required this.className,
    required this.room,
    required this.teacherId,
    required this.teacherName,
    required this.mode,
    this.allowedRadiusMeters = 50,
    this.durationSeconds = 120,
    required this.startedAt,
    required this.endsAt,
    this.endedAt,
    required this.totalEnrolledCount,
    this.quizQuestionCount = 5,
    this.gpsAccuracyMeters = 6,
    this.teacherLat = 0.0,
    this.teacherLng = 0.0,
    this.isActive = true,
    this.studentRecords = const [],
    this.quizQuestions = const [],
  });

  bool get hasTeacherLocation => teacherLat != 0.0 || teacherLng != 0.0;

  bool isActiveAt(DateTime now) => isActive && now.isBefore(endsAt);

  int get presentCount => studentRecords
      .where((r) => r.status == AttendanceRecordStatus.present)
      .length;

  int get rejectedCount => studentRecords
      .where((r) => r.status == AttendanceRecordStatus.rejected)
      .length;

  int get pendingCount {
    final explicit = studentRecords
        .where((r) => r.status == AttendanceRecordStatus.pending)
        .length;
    if (explicit > 0 || !isActive) return explicit;
    final unaccounted = totalEnrolledCount - presentCount - rejectedCount;
    return unaccounted > 0 ? unaccounted : 0;
  }

  int get absentCount {
    final explicit = studentRecords
        .where((r) => r.status == AttendanceRecordStatus.absent)
        .length;
    if (explicit > 0 || isActive) return explicit;
    final unaccounted = totalEnrolledCount - presentCount - rejectedCount;
    return unaccounted > 0 ? unaccounted : 0;
  }

  int get pendingOrAbsentCount => isActive ? pendingCount : absentCount;

  int get effectiveDenominator =>
      totalEnrolledCount > 0 ? totalEnrolledCount : studentRecords.length;

  int get attendancePercent {
    final denom = effectiveDenominator;
    if (denom <= 0) return 0;
    return ((presentCount / denom) * 100).round();
  }

  /// Remaining seconds relative to [now]; never negative.
  int remainingSecondsAt(DateTime now) {
    if (!isActive) return 0;
    final diff = endsAt.difference(now).inSeconds;
    return diff > 0 ? diff : 0;
  }

  /// Formats `mm:ss` countdown string for [now].
  String formattedRemainingAt(DateTime now) {
    final total = remainingSecondsAt(now);
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get statusLabel {
    if (isActive) return 'Active';
    if (endedAt != null) return 'Closed';
    return 'Expired';
  }

  AttendanceSession copyWith({
    String? id,
    String? classId,
    String? courseCode,
    String? className,
    String? room,
    String? teacherId,
    String? teacherName,
    AttendanceMode? mode,
    int? allowedRadiusMeters,
    int? durationSeconds,
    DateTime? startedAt,
    DateTime? endsAt,
    DateTime? endedAt,
    int? totalEnrolledCount,
    int? quizQuestionCount,
    int? gpsAccuracyMeters,
    double? teacherLat,
    double? teacherLng,
    bool? isActive,
    List<StudentAttendanceRecord>? studentRecords,
    List<QuizQuestion>? quizQuestions,
  }) {
    return AttendanceSession(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      courseCode: courseCode ?? this.courseCode,
      className: className ?? this.className,
      room: room ?? this.room,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      mode: mode ?? this.mode,
      allowedRadiusMeters: allowedRadiusMeters ?? this.allowedRadiusMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      startedAt: startedAt ?? this.startedAt,
      endsAt: endsAt ?? this.endsAt,
      endedAt: endedAt ?? this.endedAt,
      totalEnrolledCount: totalEnrolledCount ?? this.totalEnrolledCount,
      quizQuestionCount: quizQuestionCount ?? this.quizQuestionCount,
      gpsAccuracyMeters: gpsAccuracyMeters ?? this.gpsAccuracyMeters,
      teacherLat: teacherLat ?? this.teacherLat,
      teacherLng: teacherLng ?? this.teacherLng,
      isActive: isActive ?? this.isActive,
      studentRecords: studentRecords ?? this.studentRecords,
      quizQuestions: quizQuestions ?? this.quizQuestions,
    );
  }
}
