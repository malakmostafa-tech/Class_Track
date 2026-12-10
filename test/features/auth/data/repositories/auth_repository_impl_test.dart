import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/core/errors/auth_failure.dart';
import 'package:class_track/features/auth/data/datasources/firebase_auth_datasource.dart';
import 'package:class_track/features/auth/data/models/auth_user_model.dart';
import 'package:class_track/features/auth/data/repositories/auth_repository_impl.dart';

class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  FirebaseAuthException? errorToThrow;
  Object? unexpectedErrorToThrow;
  AuthUserModel userToReturn = const AuthUserModel(
    uid: 'uid-1',
    email: 'test@classtrack.edu',
    displayName: 'Test User',
  );

  @override
  AuthUserModel? get currentUser => userToReturn;

  @override
  Future<AuthUserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (unexpectedErrorToThrow != null) throw unexpectedErrorToThrow!;
    return userToReturn;
  }

  @override
  Future<AuthUserModel> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (unexpectedErrorToThrow != null) throw unexpectedErrorToThrow!;
    return userToReturn;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (unexpectedErrorToThrow != null) throw unexpectedErrorToThrow!;
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  late _FakeAuthRemoteDataSource dataSource;
  late AuthRepositoryImpl repository;

  setUp(() {
    dataSource = _FakeAuthRemoteDataSource();
    repository = AuthRepositoryImpl(dataSource);
  });

  group('AuthRepositoryImpl', () {
    test('returns AuthUser on successful sign in', () async {
      final user = await repository.signInWithEmailAndPassword(
        email: 'test@classtrack.edu',
        password: 'Password123!',
      );
      expect(user.uid, 'uid-1');
      expect(user.email, 'test@classtrack.edu');
    });

    test('maps user-not-found to email AuthFailure', () async {
      dataSource.errorToThrow = FirebaseAuthException(code: 'user-not-found');

      expect(
        () => repository.signInWithEmailAndPassword(
          email: 'missing@classtrack.edu',
          password: 'Password123!',
        ),
        throwsA(
          isA<AuthFailure>()
              .having((f) => f.code, 'code', 'user-not-found')
              .having((f) => f.field, 'field', AuthErrorField.email)
              .having((f) => f.message, 'message', 'No user found for that email.'),
        ),
      );
    });

    test('maps wrong-password to password AuthFailure', () async {
      dataSource.errorToThrow = FirebaseAuthException(code: 'wrong-password');

      expect(
        () => repository.signInWithEmailAndPassword(
          email: 'test@classtrack.edu',
          password: 'WrongPassword1',
        ),
        throwsA(
          isA<AuthFailure>()
              .having((f) => f.code, 'code', 'wrong-password')
              .having((f) => f.field, 'field', AuthErrorField.password)
              .having(
                (f) => f.message,
                'message',
                'Wrong password provided for that user.',
              ),
        ),
      );
    });

    test('maps weak-password to password AuthFailure', () async {
      dataSource.errorToThrow = FirebaseAuthException(code: 'weak-password');

      expect(
        () => repository.registerWithEmailAndPassword(
          email: 'test@classtrack.edu',
          password: 'weak1234',
        ),
        throwsA(
          isA<AuthFailure>()
              .having((f) => f.code, 'code', 'weak-password')
              .having((f) => f.field, 'field', AuthErrorField.password)
              .having(
                (f) => f.message,
                'message',
                'The password provided is too weak.',
              ),
        ),
      );
    });

    test('maps email-already-in-use to email AuthFailure', () async {
      dataSource.errorToThrow = FirebaseAuthException(
        code: 'email-already-in-use',
      );

      expect(
        () => repository.registerWithEmailAndPassword(
          email: 'existing@classtrack.edu',
          password: 'Password123!',
        ),
        throwsA(
          isA<AuthFailure>()
              .having((f) => f.code, 'code', 'email-already-in-use')
              .having((f) => f.field, 'field', AuthErrorField.email)
              .having(
                (f) => f.message,
                'message',
                'The account already exists for that email.',
              ),
        ),
      );
    });

    test('maps CONFIGURATION_NOT_FOUND internal-error to AuthFailure', () async {
      dataSource.errorToThrow = FirebaseAuthException(
        code: 'internal-error',
        message: 'An internal error has occurred. [ CONFIGURATION_NOT_FOUND ]',
      );

      expect(
        () => repository.signInWithEmailAndPassword(
          email: 'test@classtrack.edu',
          password: 'Password123!',
        ),
        throwsA(
          isA<AuthFailure>()
              .having((f) => f.code, 'code', 'configuration-not-found')
              .having((f) => f.field, 'field', AuthErrorField.general),
        ),
      );
    });
  });
}
