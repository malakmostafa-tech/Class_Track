import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/teacher_bottom_nav_bar.dart';
import '../../../../core/widgets/teacher_header_utils.dart';
import '../../../attendance/attendance.dart';
import '../../domain/entities/class_entity.dart';
import '../bloc/classes_cubit.dart';
import '../bloc/classes_state.dart';
import '../widgets/class_card.dart';
import '../widgets/create_class_dialog.dart';
import 'class_details_page.dart';

/// Screen 05 - Teacher's My Classes page displaying all created classes with
/// search, summary count + semester pill, class cards, full-width Create class
/// button, join-code callout, and Teacher bottom navigation bar.
class TeacherClassesPage extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final bool showBottomNav;

  const TeacherClassesPage({
    super.key,
    required this.teacherId,
    this.teacherName = 'Doctor',
    this.showBottomNav = true,
  });

  @override
  State<TeacherClassesPage> createState() => _TeacherClassesPageState();
}

class _TeacherClassesPageState extends State<TeacherClassesPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadClasses() {
    context.read<ClassesCubit>().loadTeacherClasses(widget.teacherId);
  }

  void _openCreateDialog() {
    CreateClassDialog.show(
      context: context,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      onSubmit: (params) {
        context.read<ClassesCubit>().createClass(params);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeSession = _resolveActiveSession(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        elevation: 0,
        title: const Text(
          'ClassTrack',
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primaryNavy,
            ),
            onPressed: _loadClasses,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TeacherInitialsAvatar(
              name: widget.teacherName,
              size: 36,
              onTap: () => TeacherBottomNavBar.navigateToTab(
                context,
                index: 3,
                teacherId: widget.teacherId,
                teacherName: widget.teacherName,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? TeacherBottomNavBar(
              currentIndex: 1,
              teacherId: widget.teacherId,
              teacherName: widget.teacherName,
            )
          : null,
      body: BlocConsumer<ClassesCubit, ClassesState>(
        listener: (context, state) {
          if (state is ClassCreatedSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Class "${state.newClass.name}" created! Join code: ${state.newClass.joinCode}',
                ),
                backgroundColor: AppColors.tealDark,
                behavior: SnackBarBehavior.floating,
              ),
            );
            _loadClasses();
          } else if (state is ClassesError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.errorRed,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ClassesLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brandBlue),
            );
          }

          if (state is ClassesError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppColors.errorRed,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _loadClasses,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is TeacherClassesLoaded) {
            return _buildContent(
              state.classes,
              activeSession: activeSession,
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  AttendanceSession? _resolveActiveSession(BuildContext context) {
    final cubit = maybeReadAttendanceCubit(context);
    if (cubit == null) return null;
    try {
      return context.watch<AttendanceSessionCubit>().state.activeSession;
    } catch (_) {
      return cubit.state.activeSession;
    }
  }

  Widget _buildContent(
    List<ClassEntity> classes, {
    AttendanceSession? activeSession,
  }) {
    final filtered = classes.where((c) {
      if (_searchQuery.isEmpty) return true;
      final nameMatches = c.name.toLowerCase().contains(_searchQuery);
      final codeMatches = c.courseCode.toLowerCase().contains(_searchQuery);
      return nameMatches || codeMatches;
    }).toList();

    final totalStudents = classes.fold<int>(
      0,
      (sum, item) => sum + item.studentCount,
    );
    final activeTerm = classes
            .map((c) => c.term.trim())
            .where((t) => t.isNotEmpty)
            .firstOrNull ??
        'Fall 2026';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '05 / TEACHER',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'My Classes',
            style: TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Your teaching schedule and class overview',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Search your classes',
            style: TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Class name or code...',
              hintStyle: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13.5,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () => _searchController.clear(),
                    )
                  : const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              filled: true,
              fillColor: AppColors.cardWhite,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.borderLight),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.brandBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Summary row + Semester badge
          Row(
            children: [
              Expanded(
                child: Text(
                  '${classes.length} ${classes.length == 1 ? 'class' : 'classes'} · $totalStudents ${totalStudents == 1 ? 'student' : 'students'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              StatusPill.blue(label: activeTerm),
            ],
          ),
          const SizedBox(height: 10),

          if (filtered.isEmpty)
            _buildEmptyState(isSearchResult: _searchQuery.isNotEmpty)
          else
            Column(
              children: filtered.map((classItem) {
                final isLive = activeSession != null &&
                    activeSession.isActive &&
                    activeSession.classId == classItem.id;
                return ClassCard(
                  classEntity: classItem,
                  liveStatusLabel:
                      isLive ? activeSession.mode.liveBadgeLabel : null,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ClassDetailsPage(
                          classEntity: classItem,
                          showBottomNav: widget.showBottomNav,
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          const SizedBox(height: 16),

          // Full-width Create class primary CTA button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _openCreateDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 22),
              label: const Text(
                'Create class',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Bottom callout banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'One code. Your whole class.',
                        style: TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Share a class join code so students can enroll before their first attendance session.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool isSearchResult}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSearchResult ? Icons.search_off_rounded : Icons.school_outlined,
            size: 52,
            color: AppColors.textMuted.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 14),
          Text(
            isSearchResult ? 'No classes match your search' : 'No classes created yet',
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isSearchResult
                ? 'Try checking the spelling or searching for another code'
                : 'Tap the button below to create your first class and share the code with your students.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
