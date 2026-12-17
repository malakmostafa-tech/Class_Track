import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/features/attendance/attendance.dart';
import 'package:class_track/features/classes/classes.dart';

void main() {
  late InMemoryAttendanceRemoteDataSource attendanceDataSource;
  late AttendanceRepositoryImpl attendanceRepository;
  late AttendanceSessionCubit attendanceCubit;

  final sampleClass = ClassEntity(
    id: 'cs201',
    name: 'Data Structures',
    courseCode: 'CS201',
    description: 'Queues, stacks, and trees.',
    joinCode: 'CT-7K2M',
    teacherId: 'teacher_maya',
    teacherName: 'Dr. Maya Chen',
    enrolledStudentIds: const ['std_01', 'std_02', 'std_03', 'std_04'],
    createdAt: DateTime(2026, 10, 1),
    isActive: true,
    room: 'Engineering 204',
    schedule: 'Mon / Wed • 10:00 AM',
    term: 'Fall 2026',
  );

  setUp(() {
    attendanceDataSource = InMemoryAttendanceRemoteDataSource()
      ..seedSampleHistory();
    attendanceRepository = AttendanceRepositoryImpl(
      remoteDataSource: attendanceDataSource,
    );
    attendanceCubit = AttendanceSessionCubit(
      repository: attendanceRepository,
      enableTicker: false,
    );
  });

  tearDown(() async {
    await attendanceCubit.close();
  });

  Widget buildPage() {
    return MaterialApp(
      home: ClassDetailsPage(
        classEntity: sampleClass,
        attendanceCubit: attendanceCubit,
      ),
    );
  }

  group('ClassDetailsPage (Screen 06)', () {
    testWidgets('renders metadata, join code, students preview, and session history', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1150);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildPage());
      await tester.pumpAndSettle();

      expect(find.text('06 / TEACHER'), findsOneWidget);
      expect(find.text('Data Structures'), findsOneWidget);
      expect(find.text('CS201 • Fall 2026'), findsOneWidget);
      expect(find.text('4 enrolled'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Dr. Maya Chen'), findsOneWidget);
      expect(find.text('Northbridge'), findsOneWidget);
      expect(find.text('CT-7K2M'), findsOneWidget);
      expect(find.text('Start attendance session'), findsOneWidget);
      expect(find.text('Students • 4'), findsOneWidget);
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('Session history'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Expired'), findsOneWidget);
    });

    testWidgets('copy join code triggers clipboard and shows confirmation snackbar', (
      tester,
    ) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.pumpWidget(buildPage());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Copy join code'));
      await tester.pumpAndSettle();

      expect(copiedText, 'CT-7K2M');
      expect(
        find.text('Join code "CT-7K2M" copied to clipboard!'),
        findsOneWidget,
      );
    });

    testWidgets('Start attendance session button navigates to StartSessionPage', (
      tester,
    ) async {
      await tester.pumpWidget(buildPage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start attendance session'));
      await tester.pumpAndSettle();

      expect(find.byType(StartSessionPage), findsOneWidget);
      expect(find.text('Start a session'), findsOneWidget);
    });
  });
}
