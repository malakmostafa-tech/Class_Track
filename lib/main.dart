import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/router/app_router.dart';
import 'app/router/app_routes.dart';
import 'core/theme/theme.dart';
import 'features/classes/classes.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final classRepository = await _createDefaultClassRepository();

  runApp(MyApp(classRepository: classRepository));
}

Future<ClassRepository> _createDefaultClassRepository() async {
  final remoteDataSource = InMemoryClassRemoteDataSource();
  final classRepository = ClassRepositoryImpl(
    remoteDataSource: remoteDataSource,
  );

  await remoteDataSource.createClass(
    ClassModel(
      id: 'cs201',
      name: 'Data Structures',
      courseCode: 'CS201',
      description:
          'Algorithms and Data Structures course covering queues, stacks, trees.',
      joinCode: 'DS2026',
      teacherId: 'teacher_maya',
      teacherName: 'Dr. Maya Chen',
      enrolledStudentIds: const ['std_01', 'std_02', 'std_03'],
      createdAt: DateTime.now().subtract(const Duration(days: 7)),
      isActive: true,
      room: 'Engineering 204',
      schedule: 'Mon / Wed • 10:00 AM',
      term: 'Fall 2026',
    ),
  );

  await remoteDataSource.createClass(
    ClassModel(
      id: 'cs202',
      name: 'Database Systems',
      courseCode: 'CS202',
      description: 'Relational & NoSQL Database design and normalization.',
      joinCode: 'DB2026',
      teacherId: 'teacher_maya',
      teacherName: 'Dr. Maya Chen',
      enrolledStudentIds: const ['std_01'],
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      isActive: true,
      room: 'Hall 3',
      schedule: 'Tue / Thu • 12:00 PM',
      term: 'Fall 2026',
    ),
  );

  return classRepository;
}

class MyApp extends StatelessWidget {
  final ClassRepository? classRepository;

  const MyApp({super.key, this.classRepository});

  @override
  Widget build(BuildContext context) {
    final repo =
        classRepository ??
        ClassRepositoryImpl(remoteDataSource: InMemoryClassRemoteDataSource());

    return BlocProvider<ClassesCubit>(
      create: (_) => ClassesCubit(
        createClassUseCase: CreateClassUseCase(repo),
        getTeacherClassesUseCase: GetTeacherClassesUseCase(repo),
        joinClassByCodeUseCase: JoinClassByCodeUseCase(repo),
        checkStudentEnrollmentUseCase: CheckStudentEnrollmentUseCase(repo),
      ),
      child: MaterialApp(
        title: 'ClassTrack',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        initialRoute: AppRoutes.initial,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}

class ClassTrackApp extends StatelessWidget {
  final CreateClassUseCase createClassUseCase;
  final GetTeacherClassesUseCase getTeacherClassesUseCase;
  final JoinClassByCodeUseCase joinClassByCodeUseCase;
  final CheckStudentEnrollmentUseCase checkStudentEnrollmentUseCase;

  const ClassTrackApp({
    super.key,
    required this.createClassUseCase,
    required this.getTeacherClassesUseCase,
    required this.joinClassByCodeUseCase,
    required this.checkStudentEnrollmentUseCase,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ClassesCubit>(
      create: (_) => ClassesCubit(
        createClassUseCase: createClassUseCase,
        getTeacherClassesUseCase: getTeacherClassesUseCase,
        joinClassByCodeUseCase: joinClassByCodeUseCase,
        checkStudentEnrollmentUseCase: checkStudentEnrollmentUseCase,
      ),
      child: MaterialApp(
        title: 'ClassTrack',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AppColors.background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.brandBlue,
            primary: AppColors.brandBlue,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.cardWhite,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
        ),
        home: const MainNavigationShell(),
      ),
    );
  }
}

/// Navigation shell allowing the developer to easily test both Doctor and Student views
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    TeacherClassesPage(
      teacherId: 'teacher_maya',
      teacherName: 'Dr. Maya Chen',
    ),
    StudentClassesPage(
      studentId: 'student_alex',
      studentName: 'Alex Rivera',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: AppColors.cardWhite,
        indicatorColor: AppColors.blueLight,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined, color: AppColors.textMuted),
            selectedIcon: Icon(Icons.menu_book_rounded, color: AppColors.brandBlue),
            label: 'Doctor View',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded, color: AppColors.textMuted),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.brandBlue),
            label: 'Student View',
          ),
        ],
      ),
    );
  }
}
