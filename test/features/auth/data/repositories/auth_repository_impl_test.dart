import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:class_track/core/errors/auth_failure.dart';
import 'package:class_track/features/auth/data/datasources/firebase_auth_datasource.dart';
import 'package:class_track/features/auth/data/datasources/firestore_user_datasource.dart';
import 'package:class_track/features/auth/data/models/auth_user_model.dart';
import 'package:class_track/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:class_track/features/auth/domain/models/user_role.dart';

class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  FirebaseAuthException? errorToThrow;
  Object? unexpectedErrorToThrow;
  AuthUserModel? activeUser;
  AuthUserModel userToReturn = const AuthUserModel(
    uid: 'uid-1',
    email: 'test@classtrack.edu',
    displayName: 'Test User',
  );
  int signOutCalls = 0;
  int deleteCurrentUserCalls = 0;

  @override
  AuthUserModel? get currentUser => activeUser;

  @override
  Future<AuthUserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (unexpectedErrorToThrow != null) throw unexpectedErrorToThrow!;
    activeUser = userToReturn;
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
    activeUser = AuthUserModel(
      uid: userToReturn.uid,
      email: email,
      displayName: displayName,
    );
    return activeUser!;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (unexpectedErrorToThrow != null) throw unexpectedErrorToThrow!;
  }

  @override
  Future<void> deleteCurrentUser() async {
    deleteCurrentUserCalls++;
    activeUser = null;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    activeUser = null;
  }
}

class _FakeUserProfileRemoteDataSource implements UserProfileRemoteDataSource {
  final Map<String, AuthUserModel> profiles = {};
  Object? saveErrorToThrow;
  Object? getErrorToThrow;

  String? lastSavedUid;
  String? lastSavedEmail;
  String? lastSavedName;
  UserRole? lastSavedRole;
  String? lastSavedUniversity;
  String? lastSavedRoleId;

  @override
  Future<void> saveUserProfile({
    required String uid,
    required String email,
    required String name,
    required UserRole role,
    String? university,
    String? roleId,
  }) async {
    if (saveErrorToThrow != null) throw saveErrorToThrow!;
    lastSavedUid = uid;
    lastSavedEmail = email;
    lastSavedName = name;
    lastSavedRole = role;
    lastSavedUniversity = university;
    lastSavedRoleId = roleId;
    profiles[uid] = AuthUserModel(
      uid: uid,
      email: email,
      displayName: name,
      role: role,
      university: university,
      roleId: roleId,
    );
  }

  @override
  Future<AuthUserModel?> getUserProfile(String uid) async {
    if (getErrorToThrow != null) throw getErrorToThrow!;
    return profiles[uid];
  }
}

void main() {
  late _FakeAuthRemoteDataSource authDataSource;
  late _FakeUserProfileRemoteDataSource profileDataSource;
  late AuthRepositoryImpl repository;

  setUp(() {
    authDataSource = _FakeAuthRemoteDataSource();
    profileDataSource = _FakeUserProfileRemoteDataSource();
    repository = AuthRepositoryImpl(authDataSource, profileDataSource);
  });

  group('AuthRepositoryImpl', () {
    test('returns AuthUser with Firestore role on successful sign in', () async {
      profileDataSource.profiles['uid-1'] = const AuthUserModel(
        uid: 'uid-1',
        email: 'maya@classtrack.edu',
        displayName: 'Dr. Maya Chen',
        role: UserRole.teacher,
      );

      final user = await repository.signInWithEmailAndPassword(
        email: 'maya@classtrack.edu',
        password: 'Password123!',
      );

      expect(user.uid, 'uid-1');
      expect(user.email, 'maya@classtrack.edu');
      expect(user.displayName, 'Dr. Maya Chen');
      expect(user.role, UserRole.teacher);
    });

    test('signs out and throws invalid-role when Firestore profile is missing', () async {
      await expectLater(
        () => repository.signInWithEmailAndPassword(
          email: 'test@classtrack.edu',
          password: 'Password123!',
        ),
        throwsA(
          isA<AuthFailure>().having((f) => f.code, 'code', 'invalid-role'),
        ),
      );
      expect(authDataSource.signOutCalls, 1);
      expect(repository.currentUser, isNull);
    });

    test('signs out and throws invalid-role when Firestore role is null/invalid', () async {
      profileDataSource.profiles['uid-1'] = AuthUserModel.fromFirestore('uid-1', {
        'uid': 'uid-1',
        'email': 'test@classtrack.edu',
        'name': 'Test User',
        'role': 'invalid-role-value',
      });

      await expectLater(
        () => repository.signInWithEmailAndPassword(
          email: 'test@classtrack.edu',
          password: 'Password123!',
        ),
        throwsA(
          isA<AuthFailure>().having((f) => f.code, 'code', 'invalid-role'),
        ),
      );
      expect(authDataSource.signOutCalls, 1);
      expect(repository.currentUser, isNull);
    });

    test('registers user and saves role and name in Firestore', () async {
      final user = await repository.registerWithEmailAndPassword(
        email: 'alex@classtrack.edu',
        password: 'Password123!',
        name: 'Alex Rivera',
        role: UserRole.student,
      );

      expect(profileDataSource.lastSavedUid, 'uid-1');
      expect(profileDataSource.lastSavedEmail, 'alex@classtrack.edu');
      expect(profileDataSource.lastSavedName, 'Alex Rivera');
      expect(profileDataSource.lastSavedRole, UserRole.student);
      expect(user.role, UserRole.student);
      expect(user.displayName, 'Alex Rivera');
    });

    test('cleans up Auth session if Firestore profile save fails on register', () async {
      profileDataSource.saveErrorToThrow = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await expectLater(
        () => repository.registerWithEmailAndPassword(
          email: 'alex@classtrack.edu',
          password: 'Password123!',
          name: 'Alex Rivera',
          role: UserRole.teacher,
        ),
        throwsA(
          isA<AuthFailure>().having((f) => f.code, 'code', 'permission-denied'),
        ),
      );

      expect(authDataSource.deleteCurrentUserCalls, 1);
      expect(authDataSource.signOutCalls, 1);
      expect(repository.currentUser, isNull);
    });

    test('cleans up Auth session and maps TimeoutException on register', () async {
      profileDataSource.saveErrorToThrow = TimeoutException('Timed out');

      await expectLater(
        () => repository.registerWithEmailAndPassword(
          email: 'alex@classtrack.edu',
          password: 'Password123!',
          name: 'Alex Rivera',
          role: UserRole.student,
        ),
        throwsA(
          isA<AuthFailure>().having((f) => f.code, 'code', 'timeout'),
        ),
      );

      expect(authDataSource.deleteCurrentUserCalls, 1);
      expect(authDataSource.signOutCalls, 1);
      expect(repository.currentUser, isNull);
    });

    test('maps user-not-found to email AuthFailure', () async {
      authDataSource.errorToThrow = FirebaseAuthException(code: 'user-not-found');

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
      authDataSource.errorToThrow = FirebaseAuthException(code: 'wrong-password');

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
      authDataSource.errorToThrow = FirebaseAuthException(code: 'weak-password');

      expect(
        () => repository.registerWithEmailAndPassword(
          email: 'test@classtrack.edu',
          password: 'weak1234',
          name: 'Test User',
          role: UserRole.student,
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
      authDataSource.errorToThrow = FirebaseAuthException(
        code: 'email-already-in-use',
      );

      expect(
        () => repository.registerWithEmailAndPassword(
          email: 'existing@classtrack.edu',
          password: 'Password123!',
          name: 'Test User',
          role: UserRole.student,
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
      authDataSource.errorToThrow = FirebaseAuthException(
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

    test('persists university and roleId on registration and returns them', () async {
      final user = await repository.registerWithEmailAndPassword(
        email: 'youssef@nct.edu.eg',
        password: 'Password123!',
        name: 'Youssef',
        role: UserRole.student,
        university: 'New Cairo Technological University',
        roleId: 'STU-2026-0042',
      );

      expect(profileDataSource.lastSavedUniversity, 'New Cairo Technological University');
      expect(profileDataSource.lastSavedRoleId, 'STU-2026-0042');
      expect(user.university, 'New Cairo Technological University');
      expect(user.roleId, 'STU-2026-0042');
    });

    test('restoreCurrentUser hydrates role, university, and roleId after restart', () async {
      authDataSource.activeUser = const AuthUserModel(
        uid: 'uid-restart-1',
        email: 'maya@nct.edu.eg',
        displayName: 'Dr. Maya',
      );
      profileDataSource.profiles['uid-restart-1'] = const AuthUserModel(
        uid: 'uid-restart-1',
        email: 'maya@nct.edu.eg',
        displayName: 'Dr. Maya',
        role: UserRole.teacher,
        university: 'Cairo University',
        roleId: 'FAC-9041',
      );

      final restored = await repository.restoreCurrentUser();

      expect(restored, isNotNull);
      expect(restored!.role, UserRole.teacher);
      expect(restored.university, 'Cairo University');
      expect(restored.roleId, 'FAC-9041');
      expect(repository.currentUser?.role, UserRole.teacher);
    });
  });
}
