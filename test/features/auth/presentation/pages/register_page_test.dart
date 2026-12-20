import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/app/router/app_router.dart';
import 'package:class_track/core/errors/auth_failure.dart';
import 'package:class_track/features/auth/domain/entities/auth_user.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/auth/domain/repositories/auth_repository.dart';
import 'package:class_track/features/auth/domain/usecases/register_with_email.dart';
import 'package:class_track/features/auth/presentation/pages/register_page.dart';
import 'package:class_track/features/classes/classes.dart';

class _FakeRegisterAuthRepository implements AuthRepository {
  AuthFailure? failureToThrow;
  UserRole? lastRegisteredRole;
  String? lastRegisteredName;
  String? lastRegisteredEmail;

  @override
  AuthUser? get currentUser => null;

  @override
  Future<AuthUser?> restoreCurrentUser() async => currentUser;

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    if (failureToThrow != null) throw failureToThrow!;
    lastRegisteredEmail = email;
    lastRegisteredName = name;
    lastRegisteredRole = role;
    return AuthUser(
      uid: 'uid-new-1',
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
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return AuthUser(uid: 'uid-1', email: email, role: UserRole.student);
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  Widget buildTestWidget({
    VoidCallback? onRegisterSuccess,
    RegisterWithEmail? registerUseCase,
    bool withRouter = false,
  }) {
    final home = RegisterPage(
      onRegisterSuccess: onRegisterSuccess,
      registerUseCase: registerUseCase,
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

  void setupDeviceSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> fillValidForm(WidgetTester tester, {String roleId = 'STU-2026-01'}) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Alex Rivera');
    await tester.enterText(fields.at(1), 'alex@classtrack.edu');
    await tester.enterText(fields.at(2), 'Password123');
    await tester.enterText(fields.at(3), 'Password123');
    await tester.enterText(fields.at(4), roleId);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
  }

  group('RegisterPage Widget Tests', () {
    testWidgets('renders all registration elements', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text("I'm joining as a"), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm password'), findsOneWidget);
      expect(find.text('University'), findsOneWidget);
      expect(find.text('Student ID'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets(
      'switching role dynamically switches ID field between Student and Teacher',
      (WidgetTester tester) async {
        setupDeviceSize(tester);
        await tester.pumpWidget(buildTestWidget());

        expect(find.text('Student ID'), findsOneWidget);
        expect(find.text('Teacher / Staff ID'), findsNothing);

        await tester.tap(find.text('Teacher'));
        await tester.pumpAndSettle();

        expect(find.text('Teacher / Staff ID'), findsOneWidget);
        expect(find.text('Student ID'), findsNothing);

        await tester.tap(find.text('Student'));
        await tester.pumpAndSettle();

        expect(find.text('Student ID'), findsOneWidget);
      },
    );

    testWidgets('validates required fields on submission', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Full name is required.'), findsOneWidget);
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Please confirm your password.'), findsOneWidget);
      expect(find.text('Student ID is required.'), findsOneWidget);
      expect(
        find.text('You must accept the Terms of Service and Privacy Policy.'),
        findsOneWidget,
      );
    });

    testWidgets('validates password mismatch correctly', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      final passwordFields = find.byType(TextField);
      await tester.enterText(passwordFields.at(2), 'Password123');
      await tester.enterText(passwordFields.at(3), 'DifferentPassword456');

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match.'), findsOneWidget);
    });

    testWidgets('allows selecting an item from the university dropdown', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Cairo University'), findsOneWidget);

      await tester.tap(find.text('Cairo University'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ain Shams University').last);
      await tester.pumpAndSettle();

      expect(find.text('Ain Shams University'), findsOneWidget);
    });

    testWidgets('shows email-already-in-use error and succeeds when resolved', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeRegisterAuthRepository()
        ..failureToThrow = const AuthFailure(
          code: 'email-already-in-use',
          message: 'The account already exists for that email.',
          field: AuthErrorField.email,
        );
      bool successCalled = false;

      await tester.pumpWidget(
        buildTestWidget(
          onRegisterSuccess: () => successCalled = true,
          registerUseCase: RegisterWithEmail(fakeRepo),
        ),
      );

      await fillValidForm(tester);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(
        find.text('The account already exists for that email.'),
        findsOneWidget,
      );
      expect(successCalled, isFalse);

      fakeRepo.failureToThrow = null;
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(successCalled, isTrue);
    });

    testWidgets('registers teacher and navigates to TeacherClassesPage', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeRegisterAuthRepository();

      await tester.pumpWidget(
        buildTestWidget(
          withRouter: true,
          registerUseCase: RegisterWithEmail(fakeRepo),
        ),
      );

      await tester.tap(find.text('Teacher'));
      await tester.pumpAndSettle();
      await fillValidForm(tester, roleId: 'FAC-9041');

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastRegisteredRole, UserRole.teacher);
      expect(fakeRepo.lastRegisteredName, 'Alex Rivera');
      expect(find.byType(TeacherClassesPage), findsOneWidget);
      expect(find.byType(RegisterPage), findsNothing);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    });

    testWidgets('registers student and navigates to StudentClassesPage', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      final fakeRepo = _FakeRegisterAuthRepository();

      await tester.pumpWidget(
        buildTestWidget(
          withRouter: true,
          registerUseCase: RegisterWithEmail(fakeRepo),
        ),
      );

      await fillValidForm(tester);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastRegisteredRole, UserRole.student);
      expect(find.byType(StudentClassesPage), findsOneWidget);
      expect(find.byType(RegisterPage), findsNothing);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    });
  });
}
