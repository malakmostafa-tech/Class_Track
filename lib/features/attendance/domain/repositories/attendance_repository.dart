import '../../../classes/domain/entities/class_entity.dart';
import '../../../quiz/domain/entities/quiz_question.dart';
import '../entities/attendance_mode.dart';
import '../entities/attendance_session.dart';
import '../entities/student_attendance_record.dart';

/// Input parameters required when launching a new attendance session.
class StartSessionParams {
  final ClassEntity targetClass;
  final AttendanceMode mode;
  final int allowedRadiusMeters;
  final int durationSeconds;
  final int gpsAccuracyMeters;
  final double teacherLat;
  final double teacherLng;
  final List<QuizQuestion> quizQuestions;

  const StartSessionParams({
    required this.targetClass,
    required this.mode,
    this.allowedRadiusMeters = 50,
    this.durationSeconds = 120,
    this.gpsAccuracyMeters = 6,
    this.teacherLat = 0.0,
    this.teacherLng = 0.0,
    this.quizQuestions = const [],
  });
}

/// Abstract contract for attendance session management and results tracking.
abstract class AttendanceRepository {
  Future<List<AttendanceSession>> getSessionsForTeacher(String teacherId);

  Future<List<AttendanceSession>> getSessionsForClass(String classId);

  Future<AttendanceSession?> getSessionById(String sessionId);

  Future<AttendanceSession> startSession(StartSessionParams params);

  Future<AttendanceSession> closeSession(
    String sessionId, {
    bool expired = false,
  });

  Future<void> submitAttendance({
    required String sessionId,
    required String classId,
    required String studentId,
    required String studentName,
    required AttendanceRecordStatus status,
    required int distanceMeters,
    int? quizScore,
  });
}
