import '../../auth/data/auth_gateway.dart';
import '../domain/nearby_profile.dart';
import 'discovery_repository.dart';

class UnavailableDiscoveryRepository implements DiscoveryRepository {
  const UnavailableDiscoveryRepository();

  @override
  Stream<List<NearbyProfile>> get updates => const Stream.empty();

  @override
  Future<AvailabilitySnapshot> fetchAvailability() => _unavailable();

  @override
  Future<void> setAvailability(AvailabilityMode mode, {DateTime? pauseUntil}) =>
      _unavailable();

  @override
  Future<void> sendPresenceHeartbeat() => _unavailable();

  @override
  Future<List<NearbyProfile>> fetchNearby() => _unavailable();

  @override
  Future<List<RecentProfile>> fetchRecent() => _unavailable();

  @override
  Future<void> clearRecent() => _unavailable();

  @override
  Future<void> dispose() async {}

  Future<T> _unavailable<T>() async =>
      throw const AuthGatewayException('discovery_not_configured');
}
