import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/features/attendance/attendance.dart';
import 'package:class_track/features/classes/classes.dart';
import 'package:class_track/features/dashboard/dashboard.dart';

void main() {
  late InMemoryClassRemoteDataSource classDataSource;
  late ClassRepositoryImpl classRepository;
  late ClassesCubit classesCubit;
  late InMemoryAttendanceRemoteDataSource attendanceDataSource;
  late AttendanceRepositoryImpl attendanceRepository;
  late AttendanceSessionCubit attendanceCubit;

  setUp(() async {
    classDataSource = InMemoryClassRemoteDataSource();
    await classDataSource.createClass(
      ClassModel(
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
      ),
    );
    classRepository = ClassRepositoryImpl(remoteDataSource: classDataSource);
    classesCubit = ClassesCubit(
      createClassUseCase: CreateClassUseCase(classRepository),
      getTeacherClassesUseCase: GetTeacherClassesUseCase(classRepository),
      joinClassByCodeUseCase: JoinClassByCodeUseCase(classRepository),
      checkStudentEnrollmentUseCase: CheckStudentEnrollmentUseCase(
        classRepository,
      ),
    );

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
    await classesCubit.close();
    await attendanceCubit.close();
  });

  Widget buildDashboard() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ClassesCubit>.value(value: classesCubit),
        BlocProvider<AttendanceSessionCubit>.value(value: attendanceCubit),
      ],
      child: MaterialApp(
        home: TeacherDashboardPage(
          teacherId: 'teacher_maya',
          teacherName: 'Dr. Maya Chen',
          attendanceCubit: attendanceCubit,
        ),
      ),
    );
  }

  group('TeacherDashboardPage (Screen 04)', () {
    testWidgets('renders KPIs, quick actions, classes, recent attendance, and nav bar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1050);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildDashboard());
      await tester.pumpAndSettle();

      expect(find.text('04 / TEACHER'), findsOneWidget);
      expect(find.textContaining(', Maya'), findsOneWidget);
      expect(find.text('MC'), findsOneWidget);
      expect(find.text('Created classes'), findsOneWidget);
      expect(find.text('Students enrolled'), findsOneWidget);
      expect(find.text('Create class'), findsOneWidget);
      expect(find.text('Start session'), findsOneWidget);
      expect(find.text('Your classes'), findsOneWidget);
      expect(find.text('Recent attendance'), findsOneWidget);
      expect(find.text('38 / 42'), findsOneWidget);
      expect(find.text('90% present'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Classes'), findsOneWidget);
      expect(find.text('Sessions'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('shows Live session banner with Monitor session CTA when active', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1050);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final classes = await classRepository.getTeacherClasses('teacher_maya');
      await attendanceCubit.startSession(
        StartSessionParams(
          targetClass: classes.first,
          mode: AttendanceMode.locationRestrictedQuiz,
          allowedRadiusMeters: 50,
        ),
      );

      await tester.pumpWidget(buildDashboard());
      await tester.pumpAndSettle();

      expect(find.text('Live session'), findsOneWidget);
      expect(find.text('Monitor session'), findsOneWidget);
      expect(find.text('CS201 • Location-Restricted Quiz'), findsOneWidget);

      await tester.tap(find.text('Monitor session'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveSessionPage), findsOneWidget);
    });
  });
}
