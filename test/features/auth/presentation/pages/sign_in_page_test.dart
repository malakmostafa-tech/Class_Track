import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/app/router/app_router.dart';
import 'package:class_track/core/errors/auth_failure.dart';
import 'package:class_track/features/auth/domain/entities/auth_user.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/auth/domain/repositories/auth_repository.dart';
import 'package:class_track/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:class_track/features/auth/presentation/pages/sign_in_page.dart';
import 'package:class_track/features/auth/presentation/pages/register_page.dart';
import 'package:class_track/features/auth/presentation/pages/reset_password_page.dart';
import 'package:class_track/features/classes/classes.dart';

class _FakeAuthRepository implements AuthRepository {
  AuthFailure? failureToThrow;
  UserRole? roleToReturn = UserRole.student;
  String uidToReturn = 'uid-1';
  String nameToReturn = 'Alex Rivera';
  Duration delay = const Duration(milliseconds: 50);

  @override
  AuthUser? get currentUser => null;

  @override
  Future<AuthUser?> restoreCurrentUser() async => currentUser;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await Future.delayed(delay);
    if (failureToThrow != null) throw failureToThrow!;
    return AuthUser(
      uid: uidToReturn,
      email: email,
      displayName: nameToReturn,
      role: roleToReturn,
    );
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  }) async {
    return AuthUser(
      uid: uidToReturn,
      email: email,
      displayName: name,
      role: role,
      university: university,
      roleId: roleId,
    );
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {}
}

void main() {
  Widget buildTestWidget({
    VoidCallback? onSignInSuccess,
    bool showDemoAccounts = true,
    SignInWithEmail? signInUseCase,
    bool withRouter = false,
  }) {
    final home = SignInPage(
      onSignInSuccess: onSignInSuccess,
      showDemoAccounts: showDemoAccounts,
      signInUseCase: signInUseCase,
    );

    if (!withRouter) {
      return MaterialApp(home: home);
    }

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
        home: home,
        onGenerateRoute: (settings) => AppRouter.generateRoute(settings),
      ),
    );
  }

  void setupDeviceSize(WidgetTester tester, {Size size = const Size(800, 1200)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('SignInPage Widget Tests', () {
    testWidgets('renders all essential elements for redesigned modern login screen', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('ClassTrack'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign in to continue to ClassTrack'), findsOneWidget);

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);

      expect(find.text('Sign In'), findsOneWidget);
      expect(
        find.text('Your role is identified automatically after sign in.'),
        findsOneWidget,
      );

      expect(find.text('Demo accounts: '), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('renders cleanly without overflow on short mobile screen', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester, size: const Size(360, 640));
      await tester.pumpWidget(buildTestWidget());

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    });

    testWidgets('hides demo accounts when showDemoAccounts is false', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget(showDemoAccounts: false));

      expect(find.text('Demo accounts: '), findsNothing);
      expect(find.text('Student'), findsNothing);
      expect(find.text('Teacher'), findsNothing);
    });

    testWidgets('shows validation errors when submitted empty', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
    });

    testWidgets('toggles password visibility when eye icon tapped', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      final toggleFinder = find.byTooltip('Show password');
      expect(toggleFinder, findsOneWidget);

      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('navigates to RegisterPage when Create Account tapped', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.text('Create your account'), findsOneWidget);
    });

    testWidgets('navigates to ResetPasswordPage when Forgot Password tapped', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordPage), findsOneWidget);
      expect(find.text('Reset your password'), findsOneWidget);
    });

    testWidgets('signs in and invokes callback on valid credentials', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeAuthRepository();
      bool successCalled = false;
      await tester.pumpWidget(
        buildTestWidget(
          onSignInSuccess: () => successCalled = true,
          signInUseCase: SignInWithEmail(fakeRepo),
        ),
      );

      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign In'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(successCalled, isTrue);
    });

    testWidgets('navigates teacher to TeacherClassesPage and clears auth stack', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeAuthRepository()
        ..roleToReturn = UserRole.teacher
        ..uidToReturn = 'teacher-123'
        ..nameToReturn = 'Dr. Maya Chen';

      await tester.pumpWidget(
        buildTestWidget(
          withRouter: true,
          signInUseCase: SignInWithEmail(fakeRepo),
        ),
      );

      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.byType(TeacherClassesPage), findsOneWidget);
      expect(find.byType(SignInPage), findsNothing);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    });

    testWidgets('navigates student to StudentClassesPage and clears auth stack', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeAuthRepository()
        ..roleToReturn = UserRole.student
        ..uidToReturn = 'student-456'
        ..nameToReturn = 'Alex Rivera';

      await tester.pumpWidget(
        buildTestWidget(
          withRouter: true,
          signInUseCase: SignInWithEmail(fakeRepo),
        ),
      );

      await tester.tap(find.text('Teacher'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.byType(StudentClassesPage), findsOneWidget);
      expect(find.byType(SignInPage), findsNothing);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    });

    testWidgets('does not navigate when resolved role is missing', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeAuthRepository()..roleToReturn = null;

      await tester.pumpWidget(
        buildTestWidget(
          withRouter: true,
          signInUseCase: SignInWithEmail(fakeRepo),
        ),
      );

      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.byType(TeacherClassesPage), findsNothing);
      expect(find.byType(StudentClassesPage), findsNothing);
      expect(
        find.text('Your account role is missing or invalid. Please contact support.'),
        findsOneWidget,
      );
    });

    testWidgets('shows email and password AuthFailure messages', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeAuthRepository()
        ..failureToThrow = const AuthFailure(
          code: 'user-not-found',
          message: 'No user found for that email.',
          field: AuthErrorField.email,
        );

      await tester.pumpWidget(
        buildTestWidget(signInUseCase: SignInWithEmail(fakeRepo)),
      );

      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('No user found for that email.'), findsOneWidget);

      fakeRepo.failureToThrow = const AuthFailure(
        code: 'wrong-password',
        message: 'Wrong password provided for that user.',
        field: AuthErrorField.password,
      );

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(
        find.text('Wrong password provided for that user.'),
        findsOneWidget,
      );
    });
  });
}
