import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/app/router/app_router.dart';
import 'package:class_track/app/router/app_routes.dart';
import 'package:class_track/features/auth/domain/entities/auth_user.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/classes/classes.dart';

void main() {
  Widget buildRouterTestApp({
    required String initialRoute,
    Object? arguments,
    AuthUser? signedInUser,
  }) {
    final repo = ClassRepositoryImpl(
      remoteDataSource: InMemoryClassRemoteDataSource(),
    );
    return BlocProvider<ClassesCubit>(
      create: (_) => ClassesCubit(
        createClassUseCase: CreateClassUseCase(repo),
        getTeacherClassesUseCase: GetTeacherClassesUseCase(repo),
        joinClassByCodeUseCase: JoinClassByCodeUseCase(repo),
        checkStudentEnrollmentUseCase: CheckStudentEnrollmentUseCase(repo),
      ),
      child: MaterialApp(
        initialRoute: initialRoute,
        onGenerateRoute: (settings) {
          final resolvedSettings =
              settings.name == initialRoute && settings.arguments == null
                  ? RouteSettings(name: settings.name, arguments: arguments)
                  : settings;
          return AppRouter.generateRoute(
            resolvedSettings,
            signedInUser: signedInUser,
          );
        },
      ),
    );
  }

  group('AppRouter Role Guard Tests', () {
    const teacherUser = AuthUser(
      uid: 'teacher-1',
      email: 'teacher@classtrack.edu',
      displayName: 'Dr. Maya Chen',
      role: UserRole.teacher,
    );
    const studentUser = AuthUser(
      uid: 'student-1',
      email: 'student@classtrack.edu',
      displayName: 'Alex Rivera',
      role: UserRole.student,
    );

    testWidgets('allows teacher to open TeacherClassesPage', (tester) async {
      await tester.pumpWidget(
        buildRouterTestApp(
          initialRoute: AppRoutes.teacherClasses,
          arguments: teacherUser,
          signedInUser: teacherUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TeacherClassesPage), findsOneWidget);
      expect(find.text('Unauthorized Access'), findsNothing);
    });

    testWidgets('allows student to open StudentClassesPage', (tester) async {
      await tester.pumpWidget(
        buildRouterTestApp(
          initialRoute: AppRoutes.studentClasses,
          arguments: studentUser,
          signedInUser: studentUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StudentClassesPage), findsOneWidget);
      expect(find.text('Unauthorized Access'), findsNothing);
    });

    testWidgets('blocks student from accessing TeacherClassesPage directly', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildRouterTestApp(
          initialRoute: AppRoutes.teacherClasses,
          arguments: teacherUser,
          signedInUser: studentUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TeacherClassesPage), findsNothing);
      expect(find.text('Unauthorized Access'), findsOneWidget);
      expect(
        find.text('Only Teacher accounts can access this page.'),
        findsOneWidget,
      );
    });

    testWidgets('blocks teacher from accessing StudentClassesPage directly', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildRouterTestApp(
          initialRoute: AppRoutes.studentClasses,
          arguments: studentUser,
          signedInUser: teacherUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StudentClassesPage), findsNothing);
      expect(find.text('Unauthorized Access'), findsOneWidget);
      expect(
        find.text('Only Student accounts can access this page.'),
        findsOneWidget,
      );
    });

    testWidgets('blocks unauthenticated access to role Classes pages', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildRouterTestApp(initialRoute: AppRoutes.teacherClasses),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TeacherClassesPage), findsNothing);
      expect(find.text('Unauthorized Access'), findsOneWidget);
    });
  });
}
