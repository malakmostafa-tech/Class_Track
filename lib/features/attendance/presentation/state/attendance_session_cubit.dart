import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/attendance_session.dart';
import '../../domain/repositories/attendance_repository.dart';

/// Immutable UI state for attendance sessions and live countdown tracking.
class AttendanceSessionState {
  final List<AttendanceSession> sessions;
  final AttendanceSession? activeSession;
  final int remainingSeconds;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  const AttendanceSessionState({
    this.sessions = const [],
    this.activeSession,
    this.remainingSeconds = 0,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  List<AttendanceSession> get historySessions =>
      sessions.where((s) => !s.isActive).toList();

  List<AttendanceSession> sessionsForClass(String classId) =>
      sessions.where((s) => s.classId == classId).toList();

  String get formattedRemainingTime {
    final clamped = remainingSeconds > 0 ? remainingSeconds : 0;
    final minutes = (clamped ~/ 60).toString().padLeft(2, '0');
    final seconds = (clamped % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  AttendanceSessionState copyWith({
    List<AttendanceSession>? sessions,
    AttendanceSession? activeSession,
    bool clearActiveSession = false,
    int? remainingSeconds,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AttendanceSessionState(
      sessions: sessions ?? this.sessions,
      activeSession:
          clearActiveSession ? null : (activeSession ?? this.activeSession),
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages starting, monitoring, ticking, and closing live attendance sessions.
class AttendanceSessionCubit extends Cubit<AttendanceSessionState> {
  final AttendanceRepository repository;
  final bool enableTicker;
  Timer? _countdownTimer;

  AttendanceSessionCubit({
    required this.repository,
    this.enableTicker = true,
  }) : super(const AttendanceSessionState());

  Future<void> loadTeacherSessions(String teacherId) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final sessions = await repository.getSessionsForTeacher(teacherId);
      final active = sessions.where((s) => s.isActive).firstOrNull;
      final remaining =
          active != null ? active.remainingSecondsAt(DateTime.now()) : 0;

      emit(
        state.copyWith(
          sessions: sessions,
          activeSession: active,
          clearActiveSession: active == null,
          remainingSeconds: remaining,
          isLoading: false,
        ),
      );

      if (active != null && remaining > 0) {
        _startCountdownTimer(active);
      } else {
        _stopCountdownTimer();
      }
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load sessions: $e',
        ),
      );
    }
  }

  Future<AttendanceSession?> startSession(StartSessionParams params) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final started = await repository.startSession(params);
      final updatedList = await repository.getSessionsForTeacher(
        params.targetClass.teacherId,
      );
      final remaining = started.remainingSecondsAt(DateTime.now());

      emit(
        state.copyWith(
          sessions: updatedList,
          activeSession: started,
          remainingSeconds: remaining,
          isSubmitting: false,
        ),
      );

      _startCountdownTimer(started);
      return started;
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: 'Failed to start session: $e',
        ),
      );
      return null;
    }
  }

  Future<AttendanceSession?> closeSession(
    String sessionId, {
    bool expired = false,
  }) async {
    _stopCountdownTimer();
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final closed = await repository.closeSession(sessionId, expired: expired);
      final updatedList = await repository.getSessionsForTeacher(
        closed.teacherId,
      );

      emit(
        state.copyWith(
          sessions: updatedList,
          clearActiveSession: true,
          remainingSeconds: 0,
          isSubmitting: false,
        ),
      );
      return closed;
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: 'Failed to close session: $e',
        ),
      );
      return null;
    }
  }

  void _startCountdownTimer(AttendanceSession session) {
    _stopCountdownTimer();
    if (!enableTicker) return;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed) {
        _stopCountdownTimer();
        return;
      }
      final currentActive = state.activeSession;
      if (currentActive == null || !currentActive.isActive) {
        _stopCountdownTimer();
        return;
      }
      final remaining = currentActive.remainingSecondsAt(DateTime.now());
      if (remaining <= 0) {
        _stopCountdownTimer();
        closeSession(currentActive.id, expired: true);
      } else if (remaining != state.remainingSeconds) {
        emit(state.copyWith(remainingSeconds: remaining));
      }
    });
  }

  void _stopCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  Future<void> close() {
    _stopCountdownTimer();
    return super.close();
  }
}
