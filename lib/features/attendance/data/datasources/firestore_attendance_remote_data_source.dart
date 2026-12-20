import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../quiz/domain/entities/quiz_question.dart';
import '../../domain/entities/attendance_mode.dart';
import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';
import 'attendance_remote_data_source.dart';

/// Cloud Firestore implementation of [AttendanceRemoteDataSource].
///
/// Persists live/closed sessions in `sessions/{sessionId}` (including
/// AI-generated `questions` and `enrolledStudentIds`) and student submissions
/// in `attendance/{sessionId}_{studentId}`.
class FirestoreAttendanceRemoteDataSource
    implements AttendanceRemoteDataSource {
  static const int _whereInChunkSize = 30;

  final FirebaseFirestore? _firestore;
  final DateTime Function() _now;

  FirestoreAttendanceRemoteDataSource({
    FirebaseFirestore? firestore,
    DateTime Function()? now,
  })  : _firestore = firestore,
        _now = now ?? DateTime.now;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection('sessions');

  CollectionReference<Map<String, dynamic>> get _attendance =>
      _db.collection('attendance');

  @override
  Future<List<AttendanceSession>> getSessionsForTeacher(
    String teacherId,
  ) async {
    final snapshot = await _sessions
        .where('teacherId', isEqualTo: teacherId)
        .get();
    final sessionIds = snapshot.docs.map((d) => d.id).toList(growable: false);
    final recordsBySession = await _fetchAttendanceBySessionIds(sessionIds);

    final items = snapshot.docs
        .map(
          (doc) => buildSessionFromMap(
            doc.id,
            doc.data(),
            recordsBySession[doc.id] ?? const [],
          ),
        )
        .toList();
    items.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items;
  }

  @override
  Future<List<AttendanceSession>> getSessionsForClass(String classId) async {
    final results = await Future.wait([
      _sessions.where('classId', isEqualTo: classId).get(),
      _attendance.where('classId', isEqualTo: classId).get(),
    ]);
    final sessionsSnap = results[0];
    final attendanceSnap = results[1];

    final recordsBySession = _groupRecordsBySessionId(attendanceSnap.docs);
    final items = sessionsSnap.docs
        .map(
          (doc) => buildSessionFromMap(
            doc.id,
            doc.data(),
            recordsBySession[doc.id] ?? const [],
          ),
        )
        .toList();
    items.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items;
  }

  @override
  Future<AttendanceSession?> getSessionById(String sessionId) async {
    final doc = await _sessions.doc(sessionId).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    final recordsSnap =
        await _attendance.where('sessionId', isEqualTo: doc.id).get();
    final records = recordsSnap.docs.map(_recordFromDoc).toList();
    return buildSessionFromMap(doc.id, data, records);
  }

  /// Real-time stream of a live/closed session and its student attendance records.
  Stream<AttendanceSession?> watchSessionById(String sessionId) {
    return _sessions.doc(sessionId).snapshots().asyncMap((doc) async {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      final recordsSnap =
          await _attendance.where('sessionId', isEqualTo: doc.id).get();
      final records = recordsSnap.docs.map(_recordFromDoc).toList();
      return buildSessionFromMap(doc.id, data, records);
    });
  }

  @override
  Future<AttendanceSession> startSession(StartSessionParams params) async {
    final now = _now();
    final endsAt = now.add(Duration(seconds: params.durationSeconds));
    final docRef = _sessions.doc();
    final target = params.targetClass;
    final enrolledIds = target.enrolledStudentIds
        .where((id) => id.trim().isNotEmpty)
        .toList(growable: false);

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
      'enrolledStudentIds': enrolledIds,
      'gpsAccuracyMeters': params.gpsAccuracyMeters,
      'questions': questionsPayload,
    });

    final initialRecords = _synthesizeMissingRecords(
      enrolledStudentIds: enrolledIds,
      submittedRecords: const [],
      isEffectiveActive: true,
    );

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
      studentRecords: initialRecords,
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

  /// Builds an [AttendanceSession] from a raw Firestore document map and its
  /// submitted attendance records, enforcing wall-clock `endTime` expiry and
  /// synthesizing `pending` / `absent` records for unsubmitted enrolled students.
  @visibleForTesting
  AttendanceSession buildSessionFromMap(
    String sessionId,
    Map<String, dynamic> data,
    List<StudentAttendanceRecord> submittedRecords,
  ) {
    final now = _now();
    final startTs = data['startTime'];
    final endTs = data['endTime'];
    final endedTs = data['endedAt'];
    final startedAt = startTs is Timestamp ? startTs.toDate() : now;
    final endsAt = endTs is Timestamp
        ? endTs.toDate()
        : startedAt.add(const Duration(minutes: 2));
    final endedAt = endedTs is Timestamp ? endedTs.toDate() : null;

    final rawIsActive = (data['status'] ?? 'active').toString() == 'active';
    final isEffectiveActive = rawIsActive && now.isBefore(endsAt);

    final rawMode = (data['mode'] ?? 'quiz').toString();
    final mode = rawMode == 'punch_in'
        ? AttendanceMode.locationPunchIn
        : AttendanceMode.locationRestrictedQuiz;

    final rawQuestions = data['questions'] as List<dynamic>? ?? const [];
    final questions = rawQuestions
        .whereType<Map<String, dynamic>>()
        .map(QuizQuestion.fromJson)
        .toList();

    final enrolledIds = (data['enrolledStudentIds'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final mergedRecords = _synthesizeMissingRecords(
      enrolledStudentIds: enrolledIds,
      submittedRecords: submittedRecords,
      isEffectiveActive: isEffectiveActive,
    );

    final storedEnrolledCount = (data['totalEnrolledCount'] as num?)?.toInt();
    final effectiveTotal = storedEnrolledCount != null && storedEnrolledCount > 0
        ? storedEnrolledCount
        : mergedRecords.length;

    return AttendanceSession(
      id: sessionId,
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
      totalEnrolledCount: effectiveTotal,
      gpsAccuracyMeters: (data['gpsAccuracyMeters'] as num?)?.toInt() ?? 6,
      teacherLat: (data['teacherLat'] as num?)?.toDouble() ?? 0.0,
      teacherLng: (data['teacherLng'] as num?)?.toDouble() ?? 0.0,
      isActive: isEffectiveActive,
      studentRecords: mergedRecords,
      quizQuestions: questions,
    );
  }

  Future<Map<String, List<StudentAttendanceRecord>>>
      _fetchAttendanceBySessionIds(List<String> sessionIds) async {
    if (sessionIds.isEmpty) return const {};
    final grouped = <String, List<StudentAttendanceRecord>>{};

    for (var i = 0; i < sessionIds.length; i += _whereInChunkSize) {
      final end = (i + _whereInChunkSize).clamp(0, sessionIds.length);
      final chunk = sessionIds.sublist(i, end);
      final snap = await _attendance.where('sessionId', whereIn: chunk).get();
      final chunkMap = _groupRecordsBySessionId(snap.docs);
      chunkMap.forEach((key, value) {
        grouped.putIfAbsent(key, () => []).addAll(value);
      });
    }
    return grouped;
  }

  Map<String, List<StudentAttendanceRecord>> _groupRecordsBySessionId(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final grouped = <String, List<StudentAttendanceRecord>>{};
    for (final doc in docs) {
      final data = doc.data();
      final sessionId = (data['sessionId'] ?? '').toString();
      if (sessionId.isEmpty) continue;
      grouped.putIfAbsent(sessionId, () => []).add(_recordFromDoc(doc));
    }
    return grouped;
  }

  StudentAttendanceRecord _recordFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> rDoc,
  ) {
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
  }

  List<StudentAttendanceRecord> _synthesizeMissingRecords({
    required List<String> enrolledStudentIds,
    required List<StudentAttendanceRecord> submittedRecords,
    required bool isEffectiveActive,
  }) {
    final submittedIds = submittedRecords.map((r) => r.studentId).toSet();
    final merged = List<StudentAttendanceRecord>.from(submittedRecords);

    for (final studentId in enrolledStudentIds) {
      if (submittedIds.contains(studentId)) continue;
      final display =
          InMemoryAttendanceRemoteDataSource.resolveStudentDisplay(studentId);
      merged.add(
        StudentAttendanceRecord(
          studentId: studentId,
          studentName: display.name,
          studentCode: display.code,
          status: isEffectiveActive
              ? AttendanceRecordStatus.pending
              : AttendanceRecordStatus.absent,
          note: isEffectiveActive
              ? null
              : 'Did not submit before session ended',
        ),
      );
    }

    return merged;
  }
}
