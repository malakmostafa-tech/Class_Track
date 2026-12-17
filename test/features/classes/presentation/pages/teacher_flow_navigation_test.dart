import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/app/router/app_router.dart';
import 'package:class_track/app/router/app_routes.dart';
import 'package:class_track/features/attendance/attendance.dart';
import 'package:class_track/features/auth/domain/entities/auth_user.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/classes/classes.dart';
import 'package:class_track/features/dashboard/dashboard.dart';
import 'package:class_track/features/profile/profile.dart';

void main() {
  const teacherUser = AuthUser(
    uid: 'teacher_maya',
    email: 'maya@northbridge.edu',
    displayName: 'Dr. Maya Chen',
    role: UserRole.teacher,
  );
  const studentUser = AuthUser(
    uid: 'std_01',
    email: 'alex@northbridge.edu',
    displayName: 'Alex Rivera',
    role: UserRole.student,
  );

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
        description: 'Trees and graphs',
        joinCode: 'CT-7K2M',
        teacherId: 'teacher_maya',
        teacherName: 'Dr. Maya Chen',
        enrolledStudentIds: const ['std_01', 'std_02'],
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

  Widget buildRouterApp({
    required String initialRoute,
    Object? arguments,
    AuthUser? signedInUser,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ClassesCubit>.value(value: classesCubit),
        BlocProvider<AttendanceSessionCubit>.value(value: attendanceCubit),
      ],
      child: MaterialApp(
        initialRoute: initialRoute,
        onGenerateRoute: (settings) {
          final resolved =
              settings.name == initialRoute && settings.arguments == null
              ? RouteSettings(name: settings.name, arguments: arguments)
              : settings;
          return AppRouter.generateRoute(resolved, signedInUser: signedInUser);
        },
      ),
    );
  }

  group('Teacher Flow Navigation & Screen 05 Parity', () {
    testWidgets('Screen 05 renders summary, Fall 2026 badge, callout, and switches bottom tabs', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1050);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildRouterApp(
          initialRoute: AppRoutes.teacherClasses,
          arguments: teacherUser,
          signedInUser: teacherUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('05 / TEACHER'), findsOneWidget);
      expect(find.text('1 class · 2 students'), findsOneWidget);
      expect(find.text('Fall 2026'), findsOneWidget);
      expect(find.text('One code. Your whole class.'), findsOneWidget);

      // Switch to Dashboard tab
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.byType(TeacherDashboardPage), findsOneWidget);

      // Switch to Sessions tab
      await tester.tap(find.text('Sessions'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionHistoryPage), findsOneWidget);

      // Switch to Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(SharedProfilePage), findsOneWidget);
    });

    testWidgets('blocks students from accessing teacher dashboard and session routes', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildRouterApp(
          initialRoute: AppRoutes.dashboard,
          arguments: teacherUser,
          signedInUser: studentUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TeacherDashboardPage), findsNothing);
      expect(find.text('Unauthorized Access'), findsOneWidget);
    });
  });
}
