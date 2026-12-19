import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../quiz/domain/entities/quiz_question.dart';
import '../../domain/entities/attendance_mode.dart';
import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';
import 'attendance_remote_data_source.dart';

/// Cloud Firestore implementation of [AttendanceRemoteDataSource].
///
/// Persists live/closed sessions in `sessions/{sessionId}` (including
/// AI-generated `questions`) and student submissions in `attendance/{id}`.
class FirestoreAttendanceRemoteDataSource
    implements AttendanceRemoteDataSource {
  final FirebaseFirestore _firestore;

  FirestoreAttendanceRemoteDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('sessions');

  CollectionReference<Map<String, dynamic>> get _attendance =>
      _firestore.collection('attendance');

  @override
  Future<List<AttendanceSession>> getSessionsForTeacher(
    String teacherId,
  ) async {
    final snapshot = await _sessions
        .where('teacherId', isEqualTo: teacherId)
        .get();
    final items = await Future.wait(snapshot.docs.map(_sessionFromDoc));
    items.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items;
  }

  @override
  Future<List<AttendanceSession>> getSessionsForClass(String classId) async {
    final snapshot = await _sessions
        .where('classId', isEqualTo: classId)
        .get();
    final items = await Future.wait(snapshot.docs.map(_sessionFromDoc));
    items.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items;
  }

  @override
  Future<AttendanceSession?> getSessionById(String sessionId) async {
    final doc = await _sessions.doc(sessionId).get();
    if (!doc.exists || doc.data() == null) return null;
    return _sessionFromDoc(doc);
  }

  /// Real-time stream of a live/closed session and its student attendance records.
  Stream<AttendanceSession?> watchSessionById(String sessionId) {
    return _sessions.doc(sessionId).snapshots().asyncMap((doc) async {
      if (!doc.exists || doc.data() == null) return null;
      return _sessionFromDoc(doc);
    });
  }

  @override
  Future<AttendanceSession> startSession(StartSessionParams params) async {
    final now = DateTime.now();
    final endsAt = now.add(Duration(seconds: params.durationSeconds));
    final docRef = _sessions.doc();
    final target = params.targetClass;

    final questionsPayload = params.quizQuestions
        .map(
          (q) => {
            'prompt': q.prompt,
            'options': q.options,
            'correctIndex': q.correctIndex,
          },
        )
        .toList();

    await docRef.set({
      'sessionId': docRef.id,
      'classId': target.id,
      'classCode': target.courseCode,
      'className': target.name,
      'room': target.room.isNotEmpty ? target.room : 'Campus Room',
      'teacherId': target.teacherId,
      'teacherName': target.teacherName,
      'mode': params.mode == AttendanceMode.locationPunchIn ? 'punch_in' : 'quiz',
      'radiusMeters': params.allowedRadiusMeters,
      'durationSeconds': params.durationSeconds,
      'teacherLat': params.teacherLat,
      'teacherLng': params.teacherLng,
      'status': 'active',
      'startTime': Timestamp.fromDate(now),
      'endTime': Timestamp.fromDate(endsAt),
      'totalEnrolledCount': target.studentCount,
      'gpsAccuracyMeters': params.gpsAccuracyMeters,
      'questions': questionsPayload,
    });

    return AttendanceSession(
      id: docRef.id,
      classId: target.id,
      courseCode: target.courseCode,
      className: target.name,
      room: target.room.isNotEmpty ? target.room : 'Campus Room',
      teacherId: target.teacherId,
      teacherName: target.teacherName,
      mode: params.mode,
      allowedRadiusMeters: params.allowedRadiusMeters,
      durationSeconds: params.durationSeconds,
      startedAt: now,
      endsAt: endsAt,
      totalEnrolledCount: target.studentCount,
      gpsAccuracyMeters: params.gpsAccuracyMeters,
      teacherLat: params.teacherLat,
      teacherLng: params.teacherLng,
      isActive: true,
      quizQuestions: params.quizQuestions,
    );
  }

  @override
  Future<AttendanceSession> closeSession(
    String sessionId, {
    bool expired = false,
  }) async {
    await _sessions.doc(sessionId).update({
      'status': 'closed',
      'endedAt': FieldValue.serverTimestamp(),
    });
    final updated = await getSessionById(sessionId);
    if (updated == null) {
      throw StateError('Attendance session "$sessionId" was not found.');
    }
    return updated;
  }

  /// Persists a student's punch-in or quiz submission into `attendance/{id}`.
  @override
  Future<void> submitAttendance({
    required String sessionId,
    required String classId,
    required String studentId,
    required String studentName,
    required AttendanceRecordStatus status,
    required int distanceMeters,
    int? quizScore,
  }) async {
    final docId = '${sessionId}_$studentId';
    await _attendance.doc(docId).set({
      'sessionId': sessionId,
      'classId': classId,
      'studentId': studentId,
      'studentName': studentName,
      'status': status.name,
      'distanceMeters': distanceMeters,
      'quizScore': quizScore,
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<AttendanceSession> _sessionFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data() ?? const <String, dynamic>{};
    final startTs = data['startTime'];
    final endTs = data['endTime'];
    final endedTs = data['endedAt'];
    final startedAt = startTs is Timestamp ? startTs.toDate() : DateTime.now();
    final endsAt = endTs is Timestamp
        ? endTs.toDate()
        : startedAt.add(const Duration(minutes: 2));
    final endedAt = endedTs is Timestamp ? endedTs.toDate() : null;

    final rawMode = (data['mode'] ?? 'quiz').toString();
    final mode = rawMode == 'punch_in'
        ? AttendanceMode.locationPunchIn
        : AttendanceMode.locationRestrictedQuiz;

    final rawQuestions = data['questions'] as List<dynamic>? ?? const [];
    final questions = rawQuestions
        .whereType<Map<String, dynamic>>()
        .map(QuizQuestion.fromJson)
        .toList();

    final recordsSnap = await _attendance
        .where('sessionId', isEqualTo: doc.id)
        .get();
    final records = recordsSnap.docs.map((rDoc) {
      final r = rDoc.data();
      final statusName = (r['status'] ?? 'present').toString();
      final status = AttendanceRecordStatus.values.firstWhere(
        (v) => v.name == statusName,
        orElse: () => AttendanceRecordStatus.present,
      );
      final subTs = r['submittedAt'];
      return StudentAttendanceRecord(
        studentId: (r['studentId'] ?? '').toString(),
        studentName: (r['studentName'] ?? 'Student').toString(),
        studentCode: (r['studentId'] ?? '').toString(),
        status: status,
        submittedAt: subTs is Timestamp ? subTs.toDate() : null,
        distanceMeters: (r['distanceMeters'] as num?)?.toInt(),
        quizScore: (r['quizScore'] as num?)?.toInt(),
      );
    }).toList();

    return AttendanceSession(
      id: doc.id,
      classId: (data['classId'] ?? '').toString(),
      courseCode: (data['classCode'] ?? '').toString(),
      className: (data['className'] ?? '').toString(),
      room: (data['room'] ?? 'Campus Room').toString(),
      teacherId: (data['teacherId'] ?? '').toString(),
      teacherName: (data['teacherName'] ?? '').toString(),
      mode: mode,
      allowedRadiusMeters: (data['radiusMeters'] as num?)?.toInt() ?? 50,
      durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 120,
      startedAt: startedAt,
      endsAt: endsAt,
      endedAt: endedAt,
      totalEnrolledCount:
          (data['totalEnrolledCount'] as num?)?.toInt() ?? records.length,
      gpsAccuracyMeters: (data['gpsAccuracyMeters'] as num?)?.toInt() ?? 6,
      teacherLat: (data['teacherLat'] as num?)?.toDouble() ?? 0.0,
      teacherLng: (data['teacherLng'] as num?)?.toDouble() ?? 0.0,
      isActive: (data['status'] ?? 'active').toString() == 'active',
      studentRecords: records,
      quizQuestions: questions,
    );
  }
}
