import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/core/services/location_service.dart';
import 'package:class_track/features/attendance/attendance.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/classes/classes.dart';
import 'package:class_track/features/classes/presentation/pages/student_class_details_page.dart';
import 'package:class_track/features/dashboard/dashboard.dart';
import 'package:class_track/features/profile/profile.dart';
import 'package:class_track/features/quiz/quiz.dart';

void main() {
  late InMemoryAttendanceRemoteDataSource attendanceDataSource;
  late AttendanceRepositoryImpl attendanceRepository;
  late AttendanceSessionCubit attendanceCubit;

  final sampleClass = ClassEntity(
    id: 'cs201',
    name: 'Data Structures',
    courseCode: 'CS201',
    description: 'Stacks, queues, and trees',
    joinCode: 'CT-7K2M',
    teacherId: 'teacher_maya',
    teacherName: 'Dr. Maya Chen',
    enrolledStudentIds: const ['std_01', 'std_02'],
    createdAt: DateTime(2026, 10, 1),
    isActive: true,
    room: 'Engineering 204',
    schedule: 'Mon / Wed • 10:00 AM',
    term: 'Fall 2026',
  );

  setUp(() {
    attendanceDataSource = InMemoryAttendanceRemoteDataSource()
      ..seedSampleHistory();
    attendanceRepository = AttendanceRepositoryImpl(
      remoteDataSource: attendanceDataSource,
    );
    attendanceCubit = AttendanceSessionCubit(
      repository: attendanceRepository,
      enableTicker: false,
    );
  });

  tearDown(() async {
    await attendanceCubit.close();
  });

  group('Student Flow & Shared Profile (Screens 09-15)', () {
    testWidgets('Screen 09 StudentDashboardPage renders live session, classes, records, and nav', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await attendanceCubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationRestrictedQuiz,
          allowedRadiusMeters: 50,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: StudentDashboardPage(
            studentId: 'std_01',
            studentName: 'Alex Rivera',
            initialClasses: [sampleClass],
            attendanceCubit: attendanceCubit,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('09 / STUDENT'), findsOneWidget);
      expect(find.textContaining(', Alex'), findsOneWidget);
      expect(find.text('AR'), findsOneWidget);
      expect(find.text('Happening now'), findsOneWidget);
      expect(find.text('Open quiz session'), findsOneWidget);
      expect(find.text('Join class'), findsOneWidget);
      expect(find.text('My attendance'), findsOneWidget);
      expect(find.text('Your classes'), findsOneWidget);
      expect(find.text('Recent records'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Classes'), findsOneWidget);
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('Screen 10 StudentClassDetailsPage renders metadata and attendance history', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await attendanceCubit.loadTeacherSessions('teacher_maya');

      await tester.pumpWidget(
        MaterialApp(
          home: StudentClassDetailsPage(
            classEntity: sampleClass,
            studentId: 'std_01',
            studentName: 'Alex Rivera',
            attendanceCubit: attendanceCubit,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('10 / STUDENT'), findsOneWidget);
      expect(find.text('Data Structures'), findsOneWidget);
      expect(find.text('Enrolled'), findsOneWidget);
      expect(find.text('9 / 10 sessions · 90%'), findsOneWidget);
      expect(find.text('Your attendance history'), findsOneWidget);
      expect(find.text('Fall 2026'), findsOneWidget);
    });

    testWidgets('Screen 11 LocationPunchInPage toggles inside/outside and navigates to Screen 14', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final session = await attendanceCubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationPunchIn,
          allowedRadiusMeters: 50,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LocationPunchInPage(
            session: session!,
            studentId: 'std_01',
            attendanceCubit: attendanceCubit,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('11 / STUDENT'), findsOneWidget);
      expect(find.text('Inside the allowed radius'), findsOneWidget);

      await tester.tap(find.text('Test outside'));
      await tester.pumpAndSettle();
      expect(find.text('Outside the allowed radius'), findsOneWidget);

      await tester.tap(find.text('Test inside'));
      await tester.pumpAndSettle();
      expect(find.text('Inside the allowed radius'), findsOneWidget);

      await tester.ensureVisible(find.text('Punch in').last);
      await tester.tap(find.text('Punch in').last);
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceConfirmationPage), findsOneWidget);
      expect(find.text("You're all checked in."), findsOneWidget);
    });

    testWidgets('Screens 12-14 QuizBriefing -> ActiveQuiz -> AttendanceConfirmation flow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final session = await attendanceCubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationRestrictedQuiz,
          allowedRadiusMeters: 50,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QuizBriefingPage(
            session: session!,
            studentId: 'std_01',
            attendanceCubit: attendanceCubit,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('12 / STUDENT'), findsOneWidget);
      expect(find.text('Ready for your quiz?'), findsOneWidget);
      expect(find.text('What qualifies you as Present'), findsOneWidget);

      await tester.ensureVisible(find.textContaining('Begin quiz'));
      await tester.tap(find.textContaining('Begin quiz'));
      await tester.pumpAndSettle();

      expect(find.byType(ActiveQuizPage), findsOneWidget);
      expect(find.text('Question 1 of 5'), findsOneWidget);

      await tester.tap(find.text('B. Stack'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 of 5 answered'), findsOneWidget);

      // Submitting with fewer than 5 answers should be blocked
      await tester.ensureVisible(find.text('Submit quiz'));
      await tester.tap(find.text('Submit quiz'));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveQuizPage), findsOneWidget);
      expect(
        find.textContaining('Please answer all 5 questions'),
        findsOneWidget,
      );

      // Answer remaining 4 questions
      final nextAnswers = ['A. O(1)', 'C. In-order', 'B. Queue', 'B. O(log n)'];
      for (final ans in nextAnswers) {
        await tester.ensureVisible(find.text('Next question'));
        await tester.tap(find.text('Next question'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(ans));
        await tester.pumpAndSettle();
      }

      await tester.ensureVisible(find.text('Submit quiz'));
      await tester.tap(find.text('Submit quiz'));
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceConfirmationPage), findsOneWidget);
      expect(find.text("You're all checked in."), findsOneWidget);
      expect(find.text('5 / 5'), findsOneWidget);
    });

    testWidgets('Screen 15 SharedProfilePage renders Student and Teacher profiles cleanly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: SharedProfilePage(
            userId: 'std_01',
            userName: 'Alex Rivera',
            email: 'alex.rivera@northbridge.edu',
            role: UserRole.student,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('15 / SHARED'), findsOneWidget);
      expect(find.text('Your profile'), findsOneWidget);
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('NB24-1048'), findsOneWidget);
      expect(find.text('Allowed'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Check-in app • Version 1.0.0'), findsOneWidget);
    });

    testWidgets('LocationPunchInPage rejects mocked or out-of-range GPS from LocationService', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final session = await attendanceCubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationPunchIn,
          allowedRadiusMeters: 50,
          teacherLat: 30.0444,
          teacherLng: 31.2357,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LocationPunchInPage(
            session: session!,
            studentId: 'std_01',
            attendanceCubit: attendanceCubit,
            locationService: _FakeLocationService(
              const LocationPosition(latitude: 30.0460, longitude: 31.2357),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Outside the allowed radius'), findsOneWidget);

      await tester.ensureVisible(find.text('Punch in').last);
      await tester.tap(find.text('Punch in').last);
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceConfirmationPage), findsNothing);
      expect(find.textContaining('Outside allowed radius'), findsOneWidget);
    });

    testWidgets('ActiveQuizPage blocks submission when outside radius or session expired', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final session = await attendanceCubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationRestrictedQuiz,
          allowedRadiusMeters: 50,
          teacherLat: 30.0444,
          teacherLng: 31.2357,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ActiveQuizPage(
            session: session!,
            studentId: 'std_01',
            attendanceCubit: attendanceCubit,
            locationService: _FakeLocationService(
              const LocationPosition(latitude: 30.0460, longitude: 31.2357),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final answers = ['B. Stack', 'A. O(1)', 'C. In-order', 'B. Queue', 'B. O(log n)'];
      for (int i = 0; i < answers.length; i++) {
        await tester.tap(find.text(answers[i]));
        await tester.pumpAndSettle();
        if (i < answers.length - 1) {
          await tester.ensureVisible(find.text('Next question'));
          await tester.tap(find.text('Next question'));
          await tester.pumpAndSettle();
        }
      }

      await tester.ensureVisible(find.text('Submit quiz'));
      await tester.tap(find.text('Submit quiz'));
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceConfirmationPage), findsNothing);
      expect(find.textContaining('Outside allowed radius'), findsOneWidget);
    });

    testWidgets(
      'LocationPunchInPage hides simulation toggle and shows Refresh GPS for real GPS sessions',
      (tester) async {
        tester.view.physicalSize = const Size(430, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final session = await attendanceCubit.startSession(
          StartSessionParams(
            targetClass: sampleClass,
            mode: AttendanceMode.locationPunchIn,
            allowedRadiusMeters: 50,
            teacherLat: 30.0444,
            teacherLng: 31.2357,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: LocationPunchInPage(
              session: session!,
              studentId: 'std_01',
              attendanceCubit: attendanceCubit,
              locationService: const _FakeLocationService(
                LocationPosition(
                  latitude: 30.0445,
                  longitude: 31.2357,
                  accuracyMeters: 5,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Test outside'), findsNothing);
        expect(find.text('Test inside'), findsNothing);
        expect(find.text('Refresh GPS'), findsOneWidget);
        expect(find.text('Inside the allowed radius'), findsOneWidget);
      },
    );
  });
}

class _FakeLocationService implements LocationService {
  final LocationPosition position;

  const _FakeLocationService(this.position);

  @override
  Future<LocationPosition> getCurrentPosition() async => position;
}
