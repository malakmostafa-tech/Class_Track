import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';
import 'package:class_track/features/auth/domain/validators/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    group('validateFullName', () {
      test('returns error when null or empty', () {
        expect(AuthValidators.validateFullName(null), isNotNull);
        expect(AuthValidators.validateFullName(''), isNotNull);
        expect(AuthValidators.validateFullName('   '), isNotNull);
      });

      test('returns error when name is single character', () {
        expect(AuthValidators.validateFullName('A'), isNotNull);
      });

      test('returns null for valid full name', () {
        expect(AuthValidators.validateFullName('Alex Rivera'), isNull);
        expect(AuthValidators.validateFullName('Dr. Tarek'), isNull);
      });
    });

    group('validateEmail', () {
      test('returns error when null or empty', () {
        expect(AuthValidators.validateEmail(null), isNotNull);
        expect(AuthValidators.validateEmail(''), isNotNull);
      });

      test('returns error for invalid email formats', () {
        expect(AuthValidators.validateEmail('invalid-email'), isNotNull);
        expect(AuthValidators.validateEmail('test@'), isNotNull);
        expect(AuthValidators.validateEmail('@domain.com'), isNotNull);
        expect(AuthValidators.validateEmail('test@domain'), isNotNull);
      });

      test('returns null for valid email format', () {
        expect(
          AuthValidators.validateEmail('alex.rivera@northbridge.edu'),
          isNull,
        );
        expect(
          AuthValidators.validateEmail('student@university.ac.uk'),
          isNull,
        );
        expect(AuthValidators.validateEmail('doctor@cairo.edu.eg'), isNull);
        expect(AuthValidators.validateEmail("o'connor@uni.edu"), isNull);
      });
    });

    group('validatePassword', () {
      test('returns error when null or empty', () {
        expect(AuthValidators.validatePassword(null), isNotNull);
        expect(AuthValidators.validatePassword(''), isNotNull);
      });

      test('returns error when password is less than 8 characters', () {
        expect(AuthValidators.validatePassword('Pass1'), isNotNull);
      });

      test('returns error when password does not contain a number', () {
        expect(AuthValidators.validatePassword('NoNumberPass'), isNotNull);
      });

      test('returns null when password meets length and number criteria', () {
        expect(AuthValidators.validatePassword('ValidPass123'), isNull);
      });
    });

    group('validateConfirmPassword', () {
      test('returns error when confirm password is empty', () {
        expect(
          AuthValidators.validateConfirmPassword('', 'Pass1234'),
          isNotNull,
        );
      });

      test('returns error when confirm password does not match', () {
        expect(
          AuthValidators.validateConfirmPassword('Different123', 'Pass1234'),
          isNotNull,
        );
      });

      test('returns null when confirm password matches', () {
        expect(
          AuthValidators.validateConfirmPassword('Pass1234', 'Pass1234'),
          isNull,
        );
      });
    });

    group('validateRoleId', () {
      test('returns error when empty for student', () {
        expect(AuthValidators.validateRoleId('', UserRole.student), isNotNull);
      });

      test('returns error when empty for teacher', () {
        expect(AuthValidators.validateRoleId('', UserRole.teacher), isNotNull);
      });

      test('returns null for valid student and teacher IDs', () {
        expect(
          AuthValidators.validateRoleId('STU-2026-8942', UserRole.student),
          isNull,
        );
        expect(
          AuthValidators.validateRoleId('FAC-9041', UserRole.teacher),
          isNull,
        );
      });
    });

    group('validateUniversity', () {
      test('returns error when empty', () {
        expect(AuthValidators.validateUniversity(null), isNotNull);
        expect(AuthValidators.validateUniversity(''), isNotNull);
      });

      test('returns null when selected', () {
        expect(
          AuthValidators.validateUniversity('Northbridge University'),
          isNull,
        );
      });
    });

    group('validateTermsAgreement', () {
      test('returns error when false', () {
        expect(AuthValidators.validateTermsAgreement(false), isNotNull);
      });

      test('returns null when true', () {
        expect(AuthValidators.validateTermsAgreement(true), isNull);
      });
    });
  });
}
