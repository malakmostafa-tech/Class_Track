import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/presentation/pages/reset_password_page.dart';
import 'package:class_track/features/auth/presentation/widgets/reset_password_confirmation.dart';

void main() {
  Widget buildTestWidget({String? initialEmail}) {
    return MaterialApp(home: ResetPasswordPage(initialEmail: initialEmail));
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
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(
        find.byType(TextField),
        'alex.rivera@northbridge.edu',
      );
      await tester.tap(find.text('Send reset link'));
      await tester.pump(); // Start loading

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 800)); // Finish delay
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
