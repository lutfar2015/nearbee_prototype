import '../domain/nearby_profile.dart';

abstract interface class DiscoveryRepository {
  Future<AvailabilitySnapshot> fetchAvailability();

  Future<void> setAvailability(AvailabilityMode mode, {DateTime? pauseUntil});

  /// Presence is deliberately a command without coordinates: location is not
  /// represented in or returned by the discovery-facing client model.
  Future<void> sendPresenceHeartbeat();

  Future<List<NearbyProfile>> fetchNearby();
  Future<List<RecentProfile>> fetchRecent();
  Future<void> clearRecent();
  Stream<List<NearbyProfile>> get updates;
  Future<void> dispose();
}
