import '../../../auth/domain/models/user_role.dart';
import 'shared_profile_page.dart';

/// Teacher-scoped wrapper around [SharedProfilePage] preserving existing route/test types.
class TeacherProfilePage extends SharedProfilePage {
  const TeacherProfilePage({
    super.key,
    required String teacherId,
    String teacherName = 'Doctor',
    super.email = '',
    super.authRepository,
    super.showBottomNav = true,
  }) : super(
          userId: teacherId,
          userName: teacherName,
          role: UserRole.teacher,
        );
}
