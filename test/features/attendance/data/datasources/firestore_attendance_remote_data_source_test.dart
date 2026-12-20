import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/features/attendance/data/datasources/firestore_attendance_remote_data_source.dart';
import 'package:class_track/features/attendance/domain/entities/attendance_mode.dart';
import 'package:class_track/features/attendance/domain/entities/attendance_session.dart';
import 'package:class_track/features/attendance/domain/entities/student_attendance_record.dart';

void main() {
  group('FirestoreAttendanceRemoteDataSource.buildSessionFromMap', () {
    test('treats session as inactive after endTime even if status is active and marks unsubmitted enrolled students absent', () {
      final fixedNow = DateTime(2026, 12, 20, 10, 5, 0);
      final dataSource = FirestoreAttendanceRemoteDataSource(
        now: () => fixedNow,
      );

      final session = dataSource.buildSessionFromMap(
        'sess_expired',
        {
          'classId': 'cs201',
          'classCode': 'CS201',
          'className': 'Data Structures',
          'teacherId': 't1',
          'teacherName': 'Dr. Maya',
          'mode': 'punch_in',
          'radiusMeters': 50,
          'durationSeconds': 120,
          'status': 'active',
          'startTime': Timestamp.fromDate(DateTime(2026, 12, 20, 10, 0, 0)),
          'endTime': Timestamp.fromDate(DateTime(2026, 12, 20, 10, 2, 0)),
          'totalEnrolledCount': 3,
          'enrolledStudentIds': ['std_01', 'std_02', 'std_03'],
        },
        [
          const StudentAttendanceRecord(
            studentId: 'std_01',
            studentName: 'Alex Rivera',
            studentCode: 'std_01',
            status: AttendanceRecordStatus.present,
            distanceMeters: 15,
          ),
        ],
      );

      expect(session.isActive, isFalse);
      expect(session.isActiveAt(fixedNow), isFalse);
      expect(session.presentCount, 1);
      expect(session.absentCount, 2);
      expect(session.pendingCount, 0);
      expect(session.studentRecords, hasLength(3));
    });

    test('keeps session active before endTime and marks unsubmitted enrolled students pending', () {
      final fixedNow = DateTime(2026, 12, 20, 10, 1, 0);
      final dataSource = FirestoreAttendanceRemoteDataSource(
        now: () => fixedNow,
      );

      final session = dataSource.buildSessionFromMap(
        'sess_live',
        {
          'classId': 'cs201',
          'classCode': 'CS201',
          'className': 'Data Structures',
          'teacherId': 't1',
          'teacherName': 'Dr. Maya',
          'mode': 'quiz',
          'radiusMeters': 50,
          'durationSeconds': 120,
          'status': 'active',
          'startTime': Timestamp.fromDate(DateTime(2026, 12, 20, 10, 0, 0)),
          'endTime': Timestamp.fromDate(DateTime(2026, 12, 20, 10, 2, 0)),
          'totalEnrolledCount': 3,
          'enrolledStudentIds': ['std_01', 'std_02', 'std_03'],
        },
        [
          const StudentAttendanceRecord(
            studentId: 'std_01',
            studentName: 'Alex Rivera',
            studentCode: 'std_01',
            status: AttendanceRecordStatus.present,
            distanceMeters: 15,
            quizScore: 5,
          ),
        ],
      );

      expect(session.isActive, isTrue);
      expect(session.isActiveAt(fixedNow), isTrue);
      expect(session.presentCount, 1);
      expect(session.pendingCount, 2);
      expect(session.absentCount, 0);
    });

    test('computes fallback absentCount for legacy closed sessions without enrolledStudentIds', () {
      final session = AttendanceSession(
        id: 'legacy_1',
        classId: 'cs201',
        courseCode: 'CS201',
        className: 'Data Structures',
        room: 'Hall 1',
        teacherId: 't1',
        teacherName: 'Dr. Maya',
        mode: AttendanceMode.locationPunchIn,
        startedAt: DateTime(2026, 12, 20, 10, 0),
        endsAt: DateTime(2026, 12, 20, 10, 2),
        totalEnrolledCount: 5,
        isActive: false,
        studentRecords: const [
          StudentAttendanceRecord(
            studentId: 's1',
            studentName: 'S1',
            studentCode: 's1',
            status: AttendanceRecordStatus.present,
          ),
          StudentAttendanceRecord(
            studentId: 's2',
            studentName: 'S2',
            studentCode: 's2',
            status: AttendanceRecordStatus.present,
          ),
        ],
      );

      expect(session.absentCount, 3);
      expect(session.pendingCount, 0);
    });
  });
}
