import '../../features/attendance/data/datasources/firestore_attendance_remote_data_source.dart';
import '../../features/attendance/data/repositories/attendance_repository_impl.dart';
import '../../features/attendance/domain/repositories/attendance_repository.dart';
import '../../features/auth/data/datasources/firebase_auth_datasource.dart';
import '../../features/auth/data/datasources/firestore_user_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/register_with_email.dart';
import '../../features/auth/domain/usecases/send_password_reset_email.dart';
import '../../features/auth/domain/usecases/sign_in_with_email.dart';
import '../../features/teacher/data/ai_quiz_generator_service.dart';

/// Lightweight composition root wiring data sources, repositories, and use cases.
abstract final class AppDependencies {
  static final AuthRemoteDataSource _authRemoteDataSource =
      FirebaseAuthRemoteDataSource();

  static final UserProfileRemoteDataSource _userProfileDataSource =
      FirestoreUserRemoteDataSource();

  static final AuthRepository authRepository = AuthRepositoryImpl(
    _authRemoteDataSource,
    _userProfileDataSource,
  );

  static final AttendanceRepository attendanceRepository =
      AttendanceRepositoryImpl(
        remoteDataSource: FirestoreAttendanceRemoteDataSource(),
      );

  static const AiQuizGeneratorService aiQuizGeneratorService =
      AiQuizGeneratorService();

  static SignInWithEmail get signInWithEmail =>
      SignInWithEmail(authRepository);

  static RegisterWithEmail get registerWithEmail =>
      RegisterWithEmail(authRepository);

  static SendPasswordResetEmail get sendPasswordResetEmail =>
      SendPasswordResetEmail(authRepository);
}
