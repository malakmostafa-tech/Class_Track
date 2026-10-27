import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/auth/presentation/widgets/auth_role_selector.dart';

void main() {
  testWidgets('AuthRoleSelector renders both Student and Teacher options', (
    WidgetTester tester,
  ) async {
    UserRole selectedRole = UserRole.student;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return AuthRoleSelector(
                selectedRole: selectedRole,
                onRoleChanged: (newRole) {
                  setState(() => selectedRole = newRole);
                },
              );
            },
          ),
        ),
      ),
    );

    expect(find.text("I'm joining as a"), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);

    // Tap Teacher option
    await tester.tap(find.text('Teacher'));
    await tester.pumpAndSettle();

    expect(selectedRole, UserRole.teacher);

    // Tap Student option
    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();

    expect(selectedRole, UserRole.student);
  });
}
