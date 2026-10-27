import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/presentation/pages/sign_in_page.dart';
import 'package:class_track/features/auth/presentation/pages/register_page.dart';
import 'package:class_track/features/auth/presentation/pages/reset_password_page.dart';

void main() {
  Widget buildTestWidget({
    VoidCallback? onSignInSuccess,
    bool showDemoAccounts = true,
  }) {
    return MaterialApp(
      home: SignInPage(
        onSignInSuccess: onSignInSuccess,
        showDemoAccounts: showDemoAccounts,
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

      // Brand and Header
      expect(find.text('ClassTrack'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign in to continue to ClassTrack'), findsOneWidget);

      // Input labels
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);

      // Primary Action
      expect(find.text('Sign In'), findsOneWidget);

      // Helper Text
      expect(
        find.text('Your role is identified automatically after sign in.'),
        findsOneWidget,
      );

      // Demo accounts
      expect(find.text('Demo accounts: '), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);

      // Footer
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('renders cleanly without overflow on short mobile screen', (
      WidgetTester tester,
    ) async {
      // Small device: 360 x 640 (standard compact Android / small phone)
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

    testWidgets('simulates sign in and invokes callback on valid credentials', (
      WidgetTester tester,
    ) async {
      setupDeviceSize(tester);
      bool successCalled = false;
      await tester.pumpWidget(
        buildTestWidget(onSignInSuccess: () => successCalled = true),
      );

      // Tap Quick Fill Student button
      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();

      // Tap Sign In
      await tester.tap(find.text('Sign In'));
      await tester.pump(); // Start loading

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 800)); // Finish delay
      await tester.pumpAndSettle();

      expect(successCalled, isTrue);
    });
  });
}
