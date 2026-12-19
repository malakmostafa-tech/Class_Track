import 'dart:math';

import '../../../classes/domain/entities/class_entity.dart';
import '../../domain/entities/attendance_mode.dart';
import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';

/// Contract for remote/local storage of attendance sessions.
abstract class AttendanceRemoteDataSource {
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

/// In-memory attendance session store decoupled from Firebase so the Teacher
/// flow works deterministically in offline environments and automated tests.
class InMemoryAttendanceRemoteDataSource
    implements AttendanceRemoteDataSource {
  final Map<String, AttendanceSession> _sessions = {};

  static const Map<String, _KnownStudent> _knownStudents = {
    'std_01': _KnownStudent(name: 'Alex Rivera', code: 'NB24-1048'),
    'std_02': _KnownStudent(name: 'Samira Patel', code: 'NB24-1062'),
    'std_03': _KnownStudent(name: 'Daniel Kim', code: 'NB24-1071'),
  };

  /// Maps a student UID to a readable display name and student code.
  static ({String name, String code}) resolveStudentDisplay(String studentId) {
    final known = _knownStudents[studentId];
    if (known != null) return (name: known.name, code: known.code);
    final normalized = studentId.trim();
    if (normalized.isEmpty) {
      return (name: 'Enrolled Student', code: 'STU-000');
    }
    return (
      name: normalized.startsWith('std_') || normalized.startsWith('student')
          ? 'Student ${normalized.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').toUpperCase()}'
          : normalized,
      code: 'ID-${normalized.toUpperCase()}',
    );
  }

  /// Populates realistic historical sessions for demo/seed classes.
  void seedSampleHistory({
    String teacherId = 'teacher_maya',
    String teacherName = 'Dr. Maya Chen',
  }) {
    if (_sessions.isNotEmpty) return;

    final now = DateTime.now();
    final recentClosedAt = DateTime(now.year, now.month, now.day, 10, 2)
        .subtract(const Duration(days: 2));
    final earlierClosedAt = DateTime(now.year, now.month, now.day, 10, 2)
        .subtract(const Duration(days: 7));

    final hist1Records = <StudentAttendanceRecord>[
      StudentAttendanceRecord(
        studentId: 'std_02',
        studentName: 'Samira Patel',
        studentCode: 'NB24-1062',
        status: AttendanceRecordStatus.present,
        submittedAt: recentClosedAt.subtract(const Duration(seconds: 75)),
        distanceMeters: 18,
        quizScore: 4,
      ),
      StudentAttendanceRecord(
        studentId: 'std_03',
        studentName: 'Daniel Kim',
        studentCode: 'NB24-1071',
        status: AttendanceRecordStatus.rejected,
        submittedAt: recentClosedAt.subtract(const Duration(seconds: 40)),
        distanceMeters: 72,
        quizScore: 5,
        note: 'Outside 50m radius',
      ),
      const StudentAttendanceRecord(
        studentId: 'std_01',
        studentName: 'Alex Rivera',
        studentCode: 'NB24-1048',
        status: AttendanceRecordStatus.absent,
        note: 'Did not submit before expiry',
      ),
    ];
    for (int i = 4; i <= 40; i++) {
      hist1Records.add(
        StudentAttendanceRecord(
          studentId: 'std_$i',
          studentName: 'Student $i',
          studentCode: 'NB24-${1040 + i}',
          status: AttendanceRecordStatus.present,
          submittedAt: recentClosedAt.subtract(Duration(seconds: 20 + i)),
          distanceMeters: 10 + (i % 25),
          quizScore: 3 + (i % 3),
        ),
      );
    }
    for (int i = 41; i <= 42; i++) {
      hist1Records.add(
        StudentAttendanceRecord(
          studentId: 'std_$i',
          studentName: 'Student $i',
          studentCode: 'NB24-${1040 + i}',
          status: AttendanceRecordStatus.absent,
          note: 'Did not submit before expiry',
        ),
      );
    }

    _sessions['sess_hist_1'] = AttendanceSession(
      id: 'sess_hist_1',
      classId: 'cs201',
      courseCode: 'CS201',
      className: 'Data Structures',
      room: 'Engineering 204',
      teacherId: teacherId,
      teacherName: teacherName,
      mode: AttendanceMode.locationRestrictedQuiz,
      allowedRadiusMeters: 50,
      durationSeconds: 120,
      startedAt: recentClosedAt.subtract(const Duration(minutes: 2)),
      endsAt: recentClosedAt,
      endedAt: recentClosedAt,
      totalEnrolledCount: 42,
      isActive: false,
      studentRecords: hist1Records,
    );

    _sessions['sess_hist_2'] = AttendanceSession(
      id: 'sess_hist_2',
      classId: 'cs201',
      courseCode: 'CS201',
      className: 'Data Structures',
      room: 'Engineering 204',
      teacherId: teacherId,
      teacherName: teacherName,
      mode: AttendanceMode.locationPunchIn,
      allowedRadiusMeters: 50,
      durationSeconds: 120,
      startedAt: earlierClosedAt.subtract(const Duration(minutes: 2)),
      endsAt: earlierClosedAt,
      endedAt: null,
      totalEnrolledCount: 42,
      isActive: false,
      studentRecords: [
        StudentAttendanceRecord(
          studentId: 'std_01',
          studentName: 'Alex Rivera',
          studentCode: 'NB24-1048',
          status: AttendanceRecordStatus.present,
          submittedAt: earlierClosedAt.subtract(const Duration(seconds: 55)),
          distanceMeters: 12,
        ),
        StudentAttendanceRecord(
          studentId: 'std_02',
          studentName: 'Samira Patel',
          studentCode: 'NB24-1062',
          status: AttendanceRecordStatus.present,
          submittedAt: earlierClosedAt.subtract(const Duration(seconds: 45)),
          distanceMeters: 21,
        ),
        const StudentAttendanceRecord(
          studentId: 'std_03',
          studentName: 'Daniel Kim',
          studentCode: 'NB24-1071',
          status: AttendanceRecordStatus.absent,
        ),
      ],
    );
  }

  @override
  Future<List<AttendanceSession>> getSessionsForTeacher(
    String teacherId,
  ) async {
    final items = _sessions.values
        .where((s) => s.teacherId == teacherId)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items;
  }

  @override
  Future<List<AttendanceSession>> getSessionsForClass(String classId) async {
    final items = _sessions.values
        .where((s) => s.classId == classId)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items;
  }

  @override
  Future<AttendanceSession?> getSessionById(String sessionId) async {
    return _sessions[sessionId];
  }

  @override
  Future<AttendanceSession> startSession(StartSessionParams params) async {
    final now = DateTime.now();
    // Close any currently active session for the same teacher cleanly.
    for (final entry in _sessions.entries.toList()) {
      final session = entry.value;
      if (session.teacherId == params.targetClass.teacherId &&
          session.isActive) {
        _sessions[entry.key] = _finalizePendingAsAbsent(
          session,
          endedAt: now,
        );
      }
    }

    final id =
        'sess_${now.millisecondsSinceEpoch}_${Random().nextInt(9999)}';
    final targetClass = params.targetClass;
    final endsAt = now.add(Duration(seconds: params.durationSeconds));

    final initialRecords = _buildInitialRecords(
      targetClass: targetClass,
      mode: params.mode,
      startedAt: now,
    );

    final created = AttendanceSession(
      id: id,
      classId: targetClass.id,
      courseCode: targetClass.courseCode,
      className: targetClass.name,
      room: targetClass.room.isNotEmpty ? targetClass.room : 'Campus Room',
      teacherId: targetClass.teacherId,
      teacherName: targetClass.teacherName,
      mode: params.mode,
      allowedRadiusMeters: params.allowedRadiusMeters,
      durationSeconds: params.durationSeconds,
      startedAt: now,
      endsAt: endsAt,
      totalEnrolledCount: targetClass.studentCount,
      gpsAccuracyMeters: params.gpsAccuracyMeters,
      teacherLat: params.teacherLat,
      teacherLng: params.teacherLng,
      isActive: true,
      studentRecords: initialRecords,
      quizQuestions: params.quizQuestions,
    );

    _sessions[id] = created;
    return created;
  }

  @override
  Future<AttendanceSession> closeSession(
    String sessionId, {
    bool expired = false,
  }) async {
    final existing = _sessions[sessionId];
    if (existing == null) {
      throw StateError('Attendance session "$sessionId" was not found.');
    }
    if (!existing.isActive) return existing;

    final now = DateTime.now();
    final closed = _finalizePendingAsAbsent(
      existing,
      endedAt: expired ? null : now,
    );
    _sessions[sessionId] = closed;
    return closed;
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
  }) async {}

  AttendanceSession _finalizePendingAsAbsent(
    AttendanceSession session, {
    DateTime? endedAt,
  }) {
    final updatedRecords = session.studentRecords.map((record) {
      if (record.status == AttendanceRecordStatus.pending) {
        return record.copyWith(
          status: AttendanceRecordStatus.absent,
          note: 'Pending expired when session closed',
        );
      }
      return record;
    }).toList();

    return session.copyWith(
      isActive: false,
      endedAt: endedAt,
      studentRecords: updatedRecords,
    );
  }

  List<StudentAttendanceRecord> _buildInitialRecords({
    required ClassEntity targetClass,
    required AttendanceMode mode,
    required DateTime startedAt,
  }) {
    if (targetClass.enrolledStudentIds.isEmpty) {
      return const [];
    }

    return targetClass.enrolledStudentIds.map((studentId) {
      final info = resolveStudentDisplay(studentId);
      return StudentAttendanceRecord(
        studentId: studentId,
        studentName: info.name,
        studentCode: info.code,
        status: AttendanceRecordStatus.pending,
        submittedAt: null,
        distanceMeters: null,
        quizScore: null,
        quizTotalQuestions: mode == AttendanceMode.locationRestrictedQuiz ? 5 : 0,
      );
    }).toList();
  }
}

class _KnownStudent {
  final String name;
  final String code;

  const _KnownStudent({required this.name, required this.code});
}
