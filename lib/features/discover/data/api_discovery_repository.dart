import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../auth/data/api_auth_gateway.dart';
import '../../auth/data/auth_gateway.dart';
import '../../../core/location/nearby_location.dart';
import '../domain/nearby_profile.dart';
import 'discovery_repository.dart';

class ApiDiscoveryRepository implements DiscoveryRepository {
  ApiDiscoveryRepository(this._authGateway, this._locationService);

  final ApiAuthGateway _authGateway;
  final NearbyLocationService _locationService;
  final StreamController<List<NearbyProfile>> _updates =
      StreamController<List<NearbyProfile>>.broadcast();
  Timer? _poller;
  bool _disposed = false;

  @override
  Stream<List<NearbyProfile>> get updates => _updates.stream;

  @override
  Future<AvailabilitySnapshot> fetchAvailability() async {
    final response = await _authGateway.authenticatedRequest(
      'GET',
      '/v1/me/availability',
    );
    final pauseUntil = response['pauseUntil'] as String?;
    return AvailabilitySnapshot(
      mode: _parseMode(response['mode'] as String),
      pauseUntil: pauseUntil == null ? null : DateTime.parse(pauseUntil),
    );
  }

  @override
  Future<void> setAvailability(
    AvailabilityMode mode, {
    DateTime? pauseUntil,
  }) async {
    await _authGateway.authenticatedRequest(
      'PUT',
      '/v1/me/availability',
      body: {
        'mode': _serializeMode(mode),
        if (mode == AvailabilityMode.paused && pauseUntil != null)
          'pauseUntil': pauseUntil.toUtc().toIso8601String(),
      },
    );
    if (mode == AvailabilityMode.available) {
      _poller?.cancel();
      _poller = null;
    } else {
      _poller?.cancel();
      _poller = null;
      if (!_updates.isClosed) _updates.add(const []);
    }
  }

  @override
  Future<void> sendPresenceHeartbeat() async {
    await _sendHeartbeat();
    _startPolling();
  }

  Future<void> _sendHeartbeat() async {
    final location = await _locationService.getCurrentLocation();
    await _authGateway.authenticatedRequest(
      'POST',
      '/v1/presence',
      body: {
        'lat': location.latitude,
        'lng': location.longitude,
        'accuracy': location.accuracy,
      },
    );
  }

  @override
  Future<List<NearbyProfile>> fetchNearby() async {
    final response = await _authGateway.authenticatedRequest(
      'GET',
      '/v1/discovery/nearby',
    );
    final profiles = response['profiles'] as List<dynamic>;
    return List<NearbyProfile>.unmodifiable(
      profiles.map(
        (profile) =>
            NearbyProfile.fromJson(Map<String, dynamic>.from(profile as Map)),
      ),
    );
  }

  @override
  Future<List<RecentProfile>> fetchRecent() async {
    final response = await _authGateway.authenticatedRequest(
      'GET',
      '/v1/discovery/recent',
    );
    final profiles = response['profiles'] as List<dynamic>;
    return List<RecentProfile>.unmodifiable(
      profiles.map((item) {
        final recent = Map<String, dynamic>.from(item as Map);
        return RecentProfile(
          profile: NearbyProfile.fromJson(
            Map<String, dynamic>.from(recent['profile'] as Map),
          ),
          dayLabel: recent['dayLabel'] as String,
        );
      }),
    );
  }

  @override
  Future<void> clearRecent() async {
    await _authGateway.authenticatedRequest('DELETE', '/v1/discovery/recent');
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _poller?.cancel();
    await _updates.close();
  }

  void _startPolling() {
    if (_disposed || _poller != null) return;
    _poller = Timer.periodic(const Duration(seconds: 15), (_) {
      unawaited(_pollOnce());
    });
  }

  Future<void> _pollOnce() async {
    try {
      await _sendHeartbeat();
      if (_disposed) return;
      final profiles = await fetchNearby();
      if (!_disposed) _updates.add(profiles);
    } on SocketException catch (error, stackTrace) {
      _reportError(error, stackTrace);
    } on HttpException catch (error, stackTrace) {
      _reportError(error, stackTrace);
    } on AuthGatewayException catch (error, stackTrace) {
      _reportError(error, stackTrace);
      if ([
        'authentication_required',
        'invalid_access_token',
        'invalid_refresh_token',
        'location_permission_required',
        'precise_location_required',
      ].contains(error.message)) {
        _poller?.cancel();
        _poller = null;
      }
    } on LocationAccessException catch (error, stackTrace) {
      _reportError(error, stackTrace);
      _poller?.cancel();
      _poller = null;
    } on FormatException catch (error, stackTrace) {
      _reportError(error, stackTrace);
    } on TypeError catch (error, stackTrace) {
      _reportError(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      _reportError(error, stackTrace);
      _poller?.cancel();
      _poller = null;
    } on TimeoutException catch (error, stackTrace) {
      _reportError(error, stackTrace);
      _poller?.cancel();
      _poller = null;
    }
  }

  void _reportError(Object error, StackTrace stackTrace) {
    if (!_disposed && !_updates.isClosed) {
      _updates.addError(error, stackTrace);
    }
  }

  static AvailabilityMode _parseMode(String mode) => switch (mode) {
    'available' => AvailabilityMode.available,
    'invisible' => AvailabilityMode.invisible,
    'paused' => AvailabilityMode.paused,
    _ => throw const FormatException('Unknown availability mode'),
  };

  static String _serializeMode(AvailabilityMode mode) => switch (mode) {
    AvailabilityMode.available => 'available',
    AvailabilityMode.invisible => 'invisible',
    AvailabilityMode.paused => 'paused',
  };
}
