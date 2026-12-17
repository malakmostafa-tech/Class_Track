/// Outcome status of an enrolled student inside an attendance session.
enum AttendanceRecordStatus {
  present,
  rejected,
  pending,
  absent;

  String get label => switch (this) {
        AttendanceRecordStatus.present => 'Present',
        AttendanceRecordStatus.rejected => 'Rejected',
        AttendanceRecordStatus.pending => 'Pending',
        AttendanceRecordStatus.absent => 'Absent',
      };
}

/// Individual student check-in / quiz submission record for a session.
class StudentAttendanceRecord {
  final String studentId;
  final String studentName;
  final String studentCode;
  final AttendanceRecordStatus status;
  final DateTime? submittedAt;
  final int? distanceMeters;
  final int? quizScore;
  final int quizTotalQuestions;
  final String? note;

  const StudentAttendanceRecord({
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    required this.status,
    this.submittedAt,
    this.distanceMeters,
    this.quizScore,
    this.quizTotalQuestions = 5,
    this.note,
  });

  StudentAttendanceRecord copyWith({
    String? studentId,
    String? studentName,
    String? studentCode,
    AttendanceRecordStatus? status,
    DateTime? submittedAt,
    int? distanceMeters,
    int? quizScore,
    int? quizTotalQuestions,
    String? note,
  }) {
    return StudentAttendanceRecord(
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentCode: studentCode ?? this.studentCode,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      quizScore: quizScore ?? this.quizScore,
      quizTotalQuestions: quizTotalQuestions ?? this.quizTotalQuestions,
      note: note ?? this.note,
    );
  }
}
