import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/domain/entities/auth_user.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/auth/domain/repositories/auth_repository.dart';
import 'package:class_track/features/auth/domain/usecases/send_password_reset_email.dart';
import 'package:class_track/features/auth/presentation/pages/reset_password_page.dart';
import 'package:class_track/features/auth/presentation/widgets/reset_password_confirmation.dart';

class _FakeResetAuthRepository implements AuthRepository {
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
    return AuthUser(
      uid: 'uid-1',
      email: email,
      displayName: name,
      role: role,
      university: university,
      roleId: roleId,
    );
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await Future.delayed(const Duration(milliseconds: 50));
  }

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return AuthUser(uid: 'uid-1', email: email);
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  Widget buildTestWidget({
    String? initialEmail,
    SendPasswordResetEmail? sendPasswordResetEmailUseCase,
  }) {
    return MaterialApp(
      home: ResetPasswordPage(
        initialEmail: initialEmail,
        sendPasswordResetEmailUseCase: sendPasswordResetEmailUseCase,
      ),
    );
  }

  group('ResetPasswordPage Widget Tests', () {
    testWidgets('renders all initial reset password elements', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Reset your password'), findsOneWidget);
      expect(find.text("Let's get you\nback to class."), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Send reset link'), findsOneWidget);
      expect(find.text('Check your inbox'), findsOneWidget);
      expect(find.text('Back to Sign In'), findsOneWidget);
    });

    testWidgets('validates empty or invalid email on submission', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());

      // Empty submission
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();

      expect(find.text('Email is required.'), findsOneWidget);

      // Invalid format submission
      await tester.enterText(find.byType(TextField), 'invalid-email-format');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address.'), findsOneWidget);
    });

    testWidgets('successful submission switches to confirmation state', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          sendPasswordResetEmailUseCase: SendPasswordResetEmail(
            _FakeResetAuthRepository(),
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextField),
        'alex.rivera@northbridge.edu',
      );
      await tester.tap(find.text('Send reset link'));
      await tester.pump(); // Start loading

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 100)); // Finish delay
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordConfirmation), findsOneWidget);
      expect(
        find.textContaining('alex.rivera@northbridge.edu'),
        findsOneWidget,
      );
      expect(find.text('Try another email'), findsOneWidget);
      expect(find.text('Back to Sign In'), findsOneWidget);

      // Tapping "Try another email" returns to form state
      await tester.tap(find.text('Try another email'));
      await tester.pumpAndSettle();

      expect(find.text("Let's get you\nback to class."), findsOneWidget);
      expect(find.text('Send reset link'), findsOneWidget);
    });
  });
}
