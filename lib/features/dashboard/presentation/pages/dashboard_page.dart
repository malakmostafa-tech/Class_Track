export 'teacher_dashboard_page.dart' show TeacherDashboardPage, openTeacherDashboard;

import 'teacher_dashboard_page.dart';

/// Route-compatible alias for [TeacherDashboardPage].
class DashboardPage extends TeacherDashboardPage {
  const DashboardPage({
    super.key,
    super.teacherId = 'teacher_maya',
    super.teacherName = 'Dr. Maya Chen',
    super.attendanceCubit,
    super.showBottomNav = true,
  });
}
