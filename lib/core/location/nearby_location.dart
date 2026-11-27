import 'package:geolocator/geolocator.dart';

class NearbyLocation {
  const NearbyLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
}

class LocationAccessException implements Exception {
  const LocationAccessException(this.code);

  final String code;

  @override
  String toString() => code;
}

class NearbyLocationService {
  static const _precisionPurposeKey = 'NearBeeDiscovery';

  Future<bool> requestPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!_isGranted(permission)) return false;
    var accuracy = await Geolocator.getLocationAccuracy();
    if (accuracy == LocationAccuracyStatus.reduced) {
      accuracy = await Geolocator.requestTemporaryFullAccuracy(
        purposeKey: _precisionPurposeKey,
      );
    }
    return accuracy == LocationAccuracyStatus.precise;
  }

  Future<bool> hasPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    if (!_isGranted(await Geolocator.checkPermission())) return false;
    return await Geolocator.getLocationAccuracy() ==
        LocationAccuracyStatus.precise;
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<NearbyLocation> getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationAccessException('location_services_disabled');
    }
    if (!_isGranted(await Geolocator.checkPermission())) {
      throw const LocationAccessException('location_permission_required');
    }
    if (await Geolocator.getLocationAccuracy() !=
        LocationAccuracyStatus.precise) {
      throw const LocationAccessException('precise_location_required');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    if (position.accuracy > 150) {
      throw const LocationAccessException('precise_location_required');
    }
    return NearbyLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
    );
  }

  bool _isGranted(LocationPermission permission) =>
      permission == LocationPermission.whileInUse ||
      permission == LocationPermission.always;
}
