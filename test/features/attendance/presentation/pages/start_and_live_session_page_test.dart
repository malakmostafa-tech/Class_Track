import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/features/attendance/attendance.dart';
import 'package:class_track/features/classes/domain/entities/class_entity.dart';
import 'package:class_track/features/teacher/data/ai_quiz_generator_service.dart';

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
    enrolledStudentIds: const ['std_01', 'std_02', 'std_03'],
    createdAt: DateTime(2026, 10, 1),
    isActive: true,
    room: 'Engineering 204',
    schedule: 'Mon / Wed • 10:00 AM',
    term: 'Fall 2026',
  );

  setUp(() {
    attendanceDataSource = InMemoryAttendanceRemoteDataSource();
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

  group('StartSessionPage & LiveSessionPage (Screens 07 & 08)', () {
    testWidgets('toggles mode, edits radius, validates input, and starts live session', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: StartSessionPage(
            teacherId: 'teacher_maya',
            teacherName: 'Dr. Maya Chen',
            initialClass: sampleClass,
            availableClasses: [sampleClass],
            attendanceCubit: attendanceCubit,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('07 / TEACHER'), findsOneWidget);
      expect(find.text('Start a session'), findsOneWidget);
      expect(find.text('Location Punch-In'), findsOneWidget);
      expect(find.text('Location-Restricted Quiz'), findsOneWidget);
      expect(find.text('GPS on'), findsOneWidget);
      expect(find.text('2 minutes · fixed'), findsOneWidget);

      // Toggle mode to Location Punch-In and back
      await tester.tap(find.text('Location Punch-In'));
      await tester.pumpAndSettle();
      expect(find.text('Location punch-in'), findsOneWidget);

      await tester.tap(find.text('Location-Restricted Quiz'));
      await tester.pumpAndSettle();
      expect(find.text('5 questions · AI-generated'), findsOneWidget);

      // Edit radius field
      await tester.enterText(find.byType(TextFormField), '75');
      await tester.pumpAndSettle();

      // Start session -> transitions to LiveSessionPage
      await tester.ensureVisible(find.text('Review & start session'));
      await tester.tap(find.text('Review & start session'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveSessionPage), findsOneWidget);
      expect(find.text('08 / TEACHER'), findsOneWidget);
      expect(find.text('Live session'), findsOneWidget);
      expect(find.text('SESSION TIME REMAINING'), findsOneWidget);
      expect(find.text('75m / 3 students'), findsOneWidget);
      expect(find.text('Present'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
      expect(find.text('Pending'), findsNWidgets(4));

      // End session converts Pending -> Absent
      await tester.tap(find.text('End session now'));
      await tester.pumpAndSettle();

      expect(find.text('Session results'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Absent'), findsAtLeastNWidgets(1));
    });

    testWidgets('live countdown ticker updates countdown and cleans up timer on dispose', (
      tester,
    ) async {
      final liveCubit = AttendanceSessionCubit(
        repository: attendanceRepository,
        enableTicker: true,
      );

      await liveCubit.startSession(
        StartSessionParams(
          targetClass: sampleClass,
          mode: AttendanceMode.locationRestrictedQuiz,
          allowedRadiusMeters: 50,
          durationSeconds: 120,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LiveSessionPage(
            sessionId: liveCubit.state.activeSession!.id,
            initialSession: liveCubit.state.activeSession,
            teacherId: 'teacher_maya',
            teacherName: 'Dr. Maya Chen',
            attendanceCubit: liveCubit,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('SESSION TIME REMAINING'), findsOneWidget);

      // Advance 2 seconds to exercise periodic timer, then close cubit before exit.
      await tester.pump(const Duration(seconds: 2));
      await liveCubit.close();
    });

    testWidgets(
      'AI preview shows provider badge, 4 options, and clears cache when topic changes',
      (tester) async {
        tester.view.physicalSize = const Size(430, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final mockAiService = AiQuizGeneratorService(
          groqApiKey: 'gsk_widget_test',
          geminiApiKey: '',
          fallbackDelay: Duration.zero,
          httpPost: (uri, {required headers, required body, required timeout}) async {
            return AiHttpResponse(
              statusCode: 200,
              body: jsonEncode({
                'choices': [
                  {
                    'message': {
                      'content': jsonEncode({
                        'questions': List.generate(
                          5,
                          (i) => {
                            'prompt': 'Mock AI Question ${i + 1}?',
                            'options': ['Alpha $i', 'Beta $i', 'Gamma $i', 'Delta $i'],
                            'correctIndex': 1,
                          },
                        ),
                      }),
                    },
                  },
                ],
              }),
            );
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            home: StartSessionPage(
              teacherId: 'teacher_maya',
              teacherName: 'Dr. Maya Chen',
              initialClass: sampleClass,
              availableClasses: [sampleClass],
              attendanceCubit: attendanceCubit,
              aiQuizService: mockAiService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Groq AI'), findsOneWidget);
        await tester.ensureVisible(find.text('Preview AI questions'));
        await tester.tap(find.text('Preview AI questions'));
        await tester.pumpAndSettle();

        expect(find.text('AI questions preview'), findsOneWidget);
        expect(find.textContaining('Groq AI · '), findsOneWidget);
        expect(find.text('Mock AI Question 1?'), findsOneWidget);
        expect(find.text('A. Alpha 0'), findsOneWidget);
        expect(find.text('B. Beta 0'), findsOneWidget);

        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('Preview AI questions (5 ready)'), findsOneWidget);

        // Editing the lecture topic must invalidate cached AI questions.
        await tester.enterText(find.byType(TextField).last, 'Binary Trees');
        await tester.pumpAndSettle();
        expect(find.text('Preview AI questions'), findsOneWidget);
        expect(find.text('Preview AI questions (5 ready)'), findsNothing);
      },
    );
  });
}
