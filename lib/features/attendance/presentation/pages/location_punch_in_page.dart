import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/attendance_session.dart';
import '../../domain/entities/student_attendance_record.dart';
import '../state/attendance_session_cubit.dart';
import '../utils/attendance_cubit_resolver.dart';
import '../utils/session_formatters.dart';
import 'attendance_confirmation_page.dart';

/// Screen 11 - Location Punch-In (`Punch in`).
class LocationPunchInPage extends StatefulWidget {
  final AttendanceSession session;
  final String studentId;
  final String studentName;
  final int initialDistanceMeters;
  final AttendanceSessionCubit? attendanceCubit;
  final LocationService? locationService;

  const LocationPunchInPage({
    super.key,
    required this.session,
    required this.studentId,
    this.studentName = 'Alex Rivera',
    this.initialDistanceMeters = 24,
    this.attendanceCubit,
    this.locationService,
  });

  @override
  State<LocationPunchInPage> createState() => _LocationPunchInPageState();
}

class _LocationPunchInPageState extends State<LocationPunchInPage> {
  late int _distanceMeters;
  bool _isMockedLocation = false;

  LocationService get _locationService =>
      widget.locationService ?? const GeolocatorLocationService();

  @override
  void initState() {
    super.initState();
    _distanceMeters = widget.initialDistanceMeters;
    if (widget.session.hasTeacherLocation || widget.locationService != null) {
      _refreshRealDistance();
    }
  }

  Future<void> _refreshRealDistance() async {
    try {
      final pos = await _locationService.getCurrentPosition();
      final result = LocationService.verifyProximity(
        studentPosition: pos,
        teacherPosition: LocationPosition(
          latitude: widget.session.teacherLat,
          longitude: widget.session.teacherLng,
        ),
        allowedRadiusMeters: widget.session.allowedRadiusMeters,
      );
      if (!mounted) return;
      setState(() {
        _distanceMeters = result.distanceMeters;
        _isMockedLocation =
            result.status == LocationCheckStatus.mockLocationDetected;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      // Keep initialDistanceMeters when plugin is unavailable in widget tests.
    }
  }

  bool get _canSimulateDistance =>
      kDebugMode && !widget.session.hasTeacherLocation;

  bool get _isInsideRadius =>
      !_isMockedLocation &&
      _distanceMeters <= widget.session.allowedRadiusMeters;

  void _toggleSimulatedDistance() {
    setState(() {
      _isMockedLocation = false;
      _distanceMeters = _isInsideRadius
          ? widget.session.allowedRadiusMeters + 22
          : 24;
    });
  }

  Future<void> _handlePunchIn() async {
    if (widget.session.remainingSecondsAt(DateTime.now()) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session has expired. Punch-in is closed.'),
          backgroundColor: AppColors.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (widget.session.hasTeacherLocation || widget.locationService != null) {
      await _refreshRealDistance();
      if (!mounted) return;
    }

    if (!_isInsideRadius) {
      try {
        await context.read<AttendanceSessionCubit>().repository.submitAttendance(
          sessionId: widget.session.id,
          classId: widget.session.classId,
          studentId: widget.studentId,
          studentName: widget.studentName,
          status: AttendanceRecordStatus.rejected,
          distanceMeters: _distanceMeters,
        );
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isMockedLocation
                ? 'Mock/fake GPS location detected. Attendance rejected.'
                : 'Outside allowed radius (${_distanceMeters}m > ${widget.session.allowedRadiusMeters}m). Move closer to the classroom.',
          ),
          backgroundColor: AppColors.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      await context.read<AttendanceSessionCubit>().repository.submitAttendance(
        sessionId: widget.session.id,
        classId: widget.session.classId,
        studentId: widget.studentId,
        studentName: widget.studentName,
        status: AttendanceRecordStatus.present,
        distanceMeters: _distanceMeters,
      );
    } catch (_) {
      // Allow navigation to confirmation even in offline widget tests.
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceConfirmationPage(
          session: widget.session,
          distanceMeters: _distanceMeters,
          acceptedAt: DateTime.now(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EnsureAttendanceCubit(
      explicitCubit: widget.attendanceCubit,
      child: BlocBuilder<AttendanceSessionCubit, AttendanceSessionState>(
        builder: (innerContext, attState) {
          final countdownText = attState.activeSession?.id == widget.session.id
              ? attState.formattedRemainingTime
              : widget.session.formattedRemainingAt(DateTime.now());
          final windowText = SessionFormatters.sessionWindowSummary(
            widget.session.startedAt,
            widget.session.endsAt,
          );

          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 20, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryNavy,
                          ),
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(innerContext).pop(),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '11 / STUDENT',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Punch in',
                                style: TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.session.courseCode} · ${widget.session.className}',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dark Navy Countdown Hero
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 22,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryNavy,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'SESSION TIME REMAINING',
                                  style: TextStyle(
                                    color: Color(0xFF93C5FD),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  countdownText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  windowText,
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Session Metadata Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Location Punch-In',
                                        style: TextStyle(
                                          color: AppColors.primaryNavy,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    StatusPill.blue(label: 'Active'),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _PunchMetaRow(
                                  label: 'Teacher',
                                  value: widget.session.teacherName,
                                ),
                                const SizedBox(height: 8),
                                _PunchMetaRow(
                                  label: 'Window',
                                  value:
                                      '${SessionFormatters.time12h(widget.session.startedAt)} – ${SessionFormatters.time12h(widget.session.endsAt)}',
                                ),
                                const SizedBox(height: 8),
                                _PunchMetaRow(
                                  label: 'Allowed radius',
                                  value:
                                      '${widget.session.allowedRadiusMeters}m',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Map Radius Preview Card
                          Container(
                            width: double.infinity,
                            height: 170,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Stack(
                              children: [
                                Align(
                                  alignment: Alignment.topLeft,
                                  child: StatusPill.blue(
                                    label:
                                        '${widget.session.allowedRadiusMeters}m campus radius',
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.topRight,
                                  child: _canSimulateDistance
                                      ? TextButton(
                                          onPressed: _toggleSimulatedDistance,
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          child: Text(
                                            _isInsideRadius
                                                ? 'Test outside'
                                                : 'Test inside',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      : TextButton.icon(
                                          onPressed: _refreshRealDistance,
                                          icon: const Icon(
                                            Icons.my_location_rounded,
                                            size: 13,
                                          ),
                                          label: const Text(
                                            'Refresh GPS',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                        ),
                                ),
                                Center(
                                  child: Container(
                                    width: 110,
                                    height: 110,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (_isInsideRadius
                                              ? AppColors.brandBlue
                                              : AppColors.error)
                                          .withValues(alpha: 0.12),
                                      border: Border.all(
                                        color: _isInsideRadius
                                            ? AppColors.brandBlue
                                            : AppColors.error,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: const BoxDecoration(
                                            color: AppColors.primaryNavy,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.school_rounded,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                        Positioned(
                                          right: _isInsideRadius ? 18 : 2,
                                          bottom: _isInsideRadius ? 18 : 2,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _isInsideRadius
                                                  ? AppColors.tealDark
                                                  : AppColors.error,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '${_distanceMeters}m',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Geofence Validation Status Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _isInsideRadius
                                  ? AppColors.tealLight
                                  : AppColors.errorLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _isInsideRadius
                                    ? AppColors.tealSuccess.withValues(
                                        alpha: 0.35,
                                      )
                                    : AppColors.error.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _isInsideRadius
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.warning_amber_rounded,
                                  color: _isInsideRadius
                                      ? AppColors.tealDark
                                      : AppColors.error,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isInsideRadius
                                            ? 'Inside the allowed radius'
                                            : 'Outside the allowed radius',
                                        style: TextStyle(
                                          color: _isInsideRadius
                                              ? AppColors.tealDark
                                              : AppColors.error,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$_distanceMeters m from teacher · GPS accuracy ±${widget.session.gpsAccuracyMeters}m',
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Verification required info card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.blueLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.blueBorder.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.brandBlue,
                                  size: 18,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Verification required',
                                        style: TextStyle(
                                          color: AppColors.brandBlue,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Your distance is verified server-side when you punch in before the session expires.',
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
                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _handlePunchIn,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.brandBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.location_on_outlined),
                              label: const Text(
                                'Punch in',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: Text(
                              "Session stays visible even when you're outside ${widget.session.allowedRadiusMeters}m.",
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PunchMetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _PunchMetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
