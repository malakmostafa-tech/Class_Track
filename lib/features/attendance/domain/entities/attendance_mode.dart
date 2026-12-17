/// Attendance verification mode chosen by a teacher when starting a session.
enum AttendanceMode {
  locationPunchIn,
  locationRestrictedQuiz;

  String get title => switch (this) {
        AttendanceMode.locationPunchIn => 'Location Punch-In',
        AttendanceMode.locationRestrictedQuiz => 'Location-Restricted Quiz',
      };

  String get subtitle => switch (this) {
        AttendanceMode.locationPunchIn =>
          'Students verify location and punch in.',
        AttendanceMode.locationRestrictedQuiz =>
          '5 native multiple-choice questions.',
      };

  String get shortLabel => switch (this) {
        AttendanceMode.locationPunchIn => 'Punch-in',
        AttendanceMode.locationRestrictedQuiz => 'Quiz',
      };

  String get liveBadgeLabel => switch (this) {
        AttendanceMode.locationPunchIn => 'Live punch-in',
        AttendanceMode.locationRestrictedQuiz => 'Live quiz',
      };
}
