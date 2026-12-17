import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di/app_dependencies.dart';
import '../state/attendance_session_cubit.dart';

/// Safely resolves [AttendanceSessionCubit] from the widget tree when available,
/// returning `null` if an isolated test only mounted `ClassesCubit`.
AttendanceSessionCubit? maybeReadAttendanceCubit(BuildContext context) {
  try {
    return context.read<AttendanceSessionCubit>();
  } catch (_) {
    return null;
  }
}

/// Ensures an [AttendanceSessionCubit] exists below [child], reusing the
/// ancestor cubit when provided or creating a fallback cubit backed by
/// [AppDependencies.attendanceRepository].
class EnsureAttendanceCubit extends StatelessWidget {
  final AttendanceSessionCubit? explicitCubit;
  final Widget child;

  const EnsureAttendanceCubit({
    super.key,
    this.explicitCubit,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (explicitCubit != null) {
      return BlocProvider<AttendanceSessionCubit>.value(
        value: explicitCubit!,
        child: child,
      );
    }
    final existing = maybeReadAttendanceCubit(context);
    if (existing != null) return child;

    return BlocProvider<AttendanceSessionCubit>(
      create: (_) => AttendanceSessionCubit(
        repository: AppDependencies.attendanceRepository,
      ),
      child: child,
    );
  }
}
