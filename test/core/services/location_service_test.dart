import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/core/services/location_service.dart';

void main() {
  const teacherPos = LocationPosition(latitude: 30.0444, longitude: 31.2357);

  group('LocationService.verifyProximity', () {
    test('accepts when distance == allowedRadiusMeters (boundary case)', () {
      // ~50m north of teacherPos (0.00045 deg latitude ≈ 50m)
      const studentAtBoundary = LocationPosition(
        latitude: 30.04485,
        longitude: 31.2357,
      );
      final distance = LocationService.distanceBetweenMeters(
        startLat: teacherPos.latitude,
        startLng: teacherPos.longitude,
        endLat: studentAtBoundary.latitude,
        endLng: studentAtBoundary.longitude,
      );

      final result = LocationService.verifyProximity(
        studentPosition: studentAtBoundary,
        teacherPosition: teacherPos,
        allowedRadiusMeters: distance,
      );

      expect(result.isAccepted, isTrue);
      expect(result.status, LocationCheckStatus.accepted);
      expect(result.distanceMeters, distance);
    });

    test('rejects when distance > allowedRadiusMeters', () {
      const studentFar = LocationPosition(
        latitude: 30.0460,
        longitude: 31.2357,
      );

      final result = LocationService.verifyProximity(
        studentPosition: studentFar,
        teacherPosition: teacherPos,
        allowedRadiusMeters: 50,
      );

      expect(result.isAccepted, isFalse);
      expect(result.status, LocationCheckStatus.outsideRadius);
      expect(result.distanceMeters, greaterThan(50));
      expect(result.message, contains('Outside allowed area'));
    });

    test('rejects when position.isMocked == true', () {
      const mockedStudent = LocationPosition(
        latitude: 30.0444,
        longitude: 31.2357,
        isMocked: true,
      );

      final result = LocationService.verifyProximity(
        studentPosition: mockedStudent,
        teacherPosition: teacherPos,
        allowedRadiusMeters: 50,
      );

      expect(result.isAccepted, isFalse);
      expect(result.status, LocationCheckStatus.mockLocationDetected);
      expect(result.message, contains('Mock/fake GPS'));
    });
  });
}
