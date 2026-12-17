import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/main.dart';
import 'package:class_track/features/classes/classes.dart';

void main() {
  testWidgets('App initializes with Splash screen on startup', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Verify that ClassTrack brand title and subtitle render.
    expect(find.text('ClassTrack'), findsOneWidget);
    expect(
      find.text('University attendance,\nconnected to your classroom.'),
      findsOneWidget,
    );

    // Drain SplashPage navigation timer to prevent pending timer error.
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
  });

  testWidgets('Navigation works from Splash to Intro to SignIn and Register', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Splash -> Intro
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    // Intro -> SignIn
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // Back to Intro -> Register
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('ClassTrack app smoke test', (WidgetTester tester) async {
    final remoteDataSource = InMemoryClassRemoteDataSource();
    final classRepository = ClassRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );

    final createClassUseCase = CreateClassUseCase(classRepository);
    final getTeacherClassesUseCase = GetTeacherClassesUseCase(classRepository);
    final joinClassByCodeUseCase = JoinClassByCodeUseCase(classRepository);
    final checkStudentEnrollmentUseCase = CheckStudentEnrollmentUseCase(
      classRepository,
    );

    await tester.pumpWidget(
      ClassTrackApp(
        createClassUseCase: createClassUseCase,
        getTeacherClassesUseCase: getTeacherClassesUseCase,
        joinClassByCodeUseCase: joinClassByCodeUseCase,
        checkStudentEnrollmentUseCase: checkStudentEnrollmentUseCase,
      ),
    );

    await tester.pumpAndSettle();

    // Verify Doctor View loads by default with title and Figma-aligned icons
    expect(find.text('My Classes'), findsOneWidget);
    expect(find.text('Doctor View'), findsOneWidget);
    expect(find.text('Student View'), findsOneWidget);
    expect(find.byIcon(Icons.menu_book_rounded), findsOneWidget);
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
  });
}
