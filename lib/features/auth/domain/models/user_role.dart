/// Represents the user's academic role within ClassTrack.
enum UserRole {
  student,
  teacher;

  bool get isStudent => this == UserRole.student;
  bool get isTeacher => this == UserRole.teacher;

  String get displayName => switch (this) {
    UserRole.student => 'Student',
    UserRole.teacher => 'Teacher',
  };

  String get idLabel => switch (this) {
    UserRole.student => 'Student ID',
    UserRole.teacher => 'Teacher / Staff ID',
  };

  String get idPlaceholder => switch (this) {
    UserRole.student => 'e.g. STU-2026-8942',
    UserRole.teacher => 'e.g. FAC-9041',
  };

  String get idHelperText => switch (this) {
    UserRole.student => 'Enter your university student registration code.',
    UserRole.teacher => 'Enter your department or staff identification code.',
  };
}
