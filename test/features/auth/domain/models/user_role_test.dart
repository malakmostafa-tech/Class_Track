import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';

void main() {
  group('UserRole', () {
    test('value returns lowercase role string for Firestore', () {
      expect(UserRole.teacher.value, 'teacher');
      expect(UserRole.student.value, 'student');
    });

    test('tryFromString parses valid roles case-insensitively', () {
      expect(UserRole.tryFromString('teacher'), UserRole.teacher);
      expect(UserRole.tryFromString('student'), UserRole.student);
      expect(UserRole.tryFromString(' TEACHER '), UserRole.teacher);
      expect(UserRole.tryFromString('Student'), UserRole.student);
    });

    test('tryFromString returns null for missing or invalid roles', () {
      expect(UserRole.tryFromString(null), isNull);
      expect(UserRole.tryFromString(''), isNull);
      expect(UserRole.tryFromString('admin'), isNull);
      expect(UserRole.tryFromString('unknown'), isNull);
    });
  });
}
