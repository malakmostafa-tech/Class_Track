import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

/// Result of a GPS location & geofence check.
class LocationPosition {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final bool isMocked;

  const LocationPosition({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters = 6.0,
    this.isMocked = false,
  });
}

enum LocationCheckStatus {
  accepted,
  outsideRadius,
  mockLocationDetected,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
}

class LocationVerificationResult {
  final LocationCheckStatus status;
  final int distanceMeters;
  final String message;

  const LocationVerificationResult({
    required this.status,
    required this.distanceMeters,
    required this.message,
  });

  bool get isAccepted => status == LocationCheckStatus.accepted;
}

/// Abstract location service so ViewModels/pages can be tested deterministically
/// without a physical GPS sensor.
abstract class LocationService {
  Future<LocationPosition> getCurrentPosition();

  /// Computes great-circle distance in metres (Haversine formula).
  static int distanceBetweenMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _toRadians(endLat - startLat);
    final dLng = _toRadians(endLng - startLng);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(startLat)) *
            math.cos(_toRadians(endLat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return (earthRadiusMeters * c).round();
  }

  /// Validates [studentPosition] against [teacherPosition] and [allowedRadiusMeters].
  /// Rejects mocked GPS (`isMocked == true`) and `distance > allowedRadiusMeters`.
  /// Boundary `distance == allowedRadiusMeters` is accepted.
  static LocationVerificationResult verifyProximity({
    required LocationPosition studentPosition,
    required LocationPosition teacherPosition,
    required int allowedRadiusMeters,
  }) {
    if (studentPosition.isMocked) {
      return const LocationVerificationResult(
        status: LocationCheckStatus.mockLocationDetected,
        distanceMeters: 0,
        message: 'Mock/fake GPS location detected. Attendance rejected.',
      );
    }

    final distance = distanceBetweenMeters(
      startLat: teacherPosition.latitude,
      startLng: teacherPosition.longitude,
      endLat: studentPosition.latitude,
      endLng: studentPosition.longitude,
    );

    if (distance <= allowedRadiusMeters) {
      return LocationVerificationResult(
        status: LocationCheckStatus.accepted,
        distanceMeters: distance,
        message: 'Inside allowed radius (${distance}m / ${allowedRadiusMeters}m).',
      );
    }

    return LocationVerificationResult(
      status: LocationCheckStatus.outsideRadius,
      distanceMeters: distance,
      message:
          'Outside allowed area (${distance}m > ${allowedRadiusMeters}m).',
    );
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
}

/// Thrown when device GPS is disabled or location permission is denied.
class LocationException implements Exception {
  final LocationCheckStatus status;
  final String message;

  const LocationException(this.status, this.message);

  @override
  String toString() => message;
}

/// Production [LocationService] backed by the `geolocator` plugin.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationPosition> getCurrentPosition() async {
    final enabled = await Geolocator.isLocationServiceEnabled().timeout(
      const Duration(seconds: 3),
    );
    if (!enabled) {
      throw const LocationException(
        LocationCheckStatus.serviceDisabled,
        'Location services are disabled. Please enable GPS.',
      );
    }

    var permission = await Geolocator.checkPermission().timeout(
      const Duration(seconds: 3),
    );
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission().timeout(
        const Duration(seconds: 15),
      );
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        LocationCheckStatus.permissionDenied,
        'Location permission denied. Allow GPS access to continue.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        LocationCheckStatus.permissionDeniedForever,
        'Location permission permanently denied. Enable it in app settings.',
      );
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return LocationPosition(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracyMeters: pos.accuracy,
      isMocked: pos.isMocked,
    );
  }
}
