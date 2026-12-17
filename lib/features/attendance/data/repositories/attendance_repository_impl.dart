import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_data_source.dart';

/// Concrete implementation of [AttendanceRepository] delegating to [AttendanceRemoteDataSource].
class AttendanceRepositoryImpl implements AttendanceRepository {
  final AttendanceRemoteDataSource remoteDataSource;

  const AttendanceRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<AttendanceSession>> getSessionsForTeacher(String teacherId) {
    return remoteDataSource.getSessionsForTeacher(teacherId);
  }

  @override
  Future<List<AttendanceSession>> getSessionsForClass(String classId) {
    return remoteDataSource.getSessionsForClass(classId);
  }

  @override
  Future<AttendanceSession?> getSessionById(String sessionId) {
    return remoteDataSource.getSessionById(sessionId);
  }

  @override
  Future<AttendanceSession> startSession(StartSessionParams params) {
    return remoteDataSource.startSession(params);
  }

  @override
  Future<AttendanceSession> closeSession(
    String sessionId, {
    bool expired = false,
  }) {
    return remoteDataSource.closeSession(sessionId, expired: expired);
  }

  @override
  Future<void> submitAttendance({
    required String sessionId,
    required String classId,
    required String studentId,
    required String studentName,
    required AttendanceRecordStatus status,
    required int distanceMeters,
    int? quizScore,
  }) {
    return remoteDataSource.submitAttendance(
      sessionId: sessionId,
      classId: classId,
      studentId: studentId,
      studentName: studentName,
      status: status,
      distanceMeters: distanceMeters,
      quizScore: quizScore,
    );
  }
}
