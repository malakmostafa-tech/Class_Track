import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/presentation/pages/register_page.dart';

void main() {
  Widget buildTestWidget({VoidCallback? onRegisterSuccess}) {
    return MaterialApp(
      home: RegisterPage(onRegisterSuccess: onRegisterSuccess),
    );
  }

  void setupDeviceSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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

        // Tap Teacher
        await tester.tap(find.text('Teacher'));
        await tester.pumpAndSettle();

        expect(find.text('Teacher / Staff ID'), findsOneWidget);
        expect(find.text('Student ID'), findsNothing);

        // Tap Student back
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

      // Enter password
      final passwordFields = find.byType(TextField);
      // Index 2 is password, Index 3 is confirm password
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

      // Initial selection should be present
      expect(find.text('Cairo University'), findsOneWidget);

      // Tap the dropdown to open the menu
      await tester.tap(find.text('Cairo University'));
      await tester.pumpAndSettle();

      // Tap another university option, e.g. Ain Shams University
      await tester.tap(find.text('Ain Shams University').last);
      await tester.pumpAndSettle();

      // Selected university should now be displayed
      expect(find.text('Ain Shams University'), findsOneWidget);
    });
  });
}
