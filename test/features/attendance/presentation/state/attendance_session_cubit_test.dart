import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/features/attendance/attendance.dart';
import 'package:class_track/features/classes/domain/entities/class_entity.dart';

void main() {
  late InMemoryAttendanceRemoteDataSource remoteDataSource;
  late AttendanceRepositoryImpl repository;
  late AttendanceSessionCubit cubit;

  final sampleClass = ClassEntity(
    id: 'cs201',
    name: 'Data Structures',
    courseCode: 'CS201',
    description: 'Queues, stacks, and trees',
    joinCode: 'CT-7K2M',
    teacherId: 'teacher_maya',
    teacherName: 'Dr. Maya Chen',
    enrolledStudentIds: const ['std_01', 'std_02', 'std_03'],
    createdAt: DateTime(2026, 10, 1),
    isActive: true,
    room: 'Engineering 204',
    schedule: 'Mon / Wed • 10:00 AM',
    term: 'Fall 2026',
  );

  setUp(() {
    remoteDataSource = InMemoryAttendanceRemoteDataSource()
      ..seedSampleHistory();
    repository = AttendanceRepositoryImpl(remoteDataSource: remoteDataSource);
    cubit = AttendanceSessionCubit(
      repository: repository,
      enableTicker: false,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('AttendanceSessionCubit', () {
    test('loads seeded session history for teacher', () async {
      await cubit.loadTeacherSessions('teacher_maya');

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.sessions.length, 2);
      expect(cubit.state.activeSession, isNull);
      expect(cubit.state.historySessions.first.presentCount, 38);
      expect(cubit.state.historySessions.first.effectiveDenominator, 42);
      expect(cubit.state.historySessions.first.attendancePercent, 90);
    });

    test('startSession creates an active session with pending students', () async {
      final started = await cubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationRestrictedQuiz,
          allowedRadiusMeters: 75,
        ),
      );

      expect(started, isNotNull);
      expect(started!.isActive, isTrue);
      expect(started.allowedRadiusMeters, 75);
      expect(started.mode, AttendanceMode.locationRestrictedQuiz);
      expect(started.pendingCount, 3);
      expect(cubit.state.activeSession?.id, started.id);
      expect(cubit.state.remainingSeconds, greaterThan(0));
    });

    test('closeSession transitions pending students to absent and clears active session', () async {
      final started = await cubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationPunchIn,
          allowedRadiusMeters: 50,
        ),
      );
      expect(started, isNotNull);

      final closed = await cubit.closeSession(started!.id);

      expect(closed, isNotNull);
      expect(closed!.isActive, isFalse);
      expect(closed.statusLabel, 'Closed');
      expect(closed.pendingCount, 0);
      expect(closed.absentCount, 3);
      expect(cubit.state.activeSession, isNull);
    });
  });
}
