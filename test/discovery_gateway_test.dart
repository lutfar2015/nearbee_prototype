import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/core/location/nearby_location.dart';
import 'package:nearbee/features/auth/data/api_auth_gateway.dart';
import 'package:nearbee/features/discover/data/api_discovery_repository.dart';
import 'package:nearbee/features/discover/domain/nearby_profile.dart';

class _MemoryTokenStorage implements AuthTokenStorage {
  final values = <String, String>{'auth.access_token': 'access-test'};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> clear() async => values.clear();
}

class _FixedLocationService extends NearbyLocationService {
  @override
  Future<NearbyLocation> getCurrentLocation() async => const NearbyLocation(
    latitude: 37.7749,
    longitude: -122.4194,
    accuracy: 80,
  );
}

void main() {
  late HttpServer server;
  late ApiAuthGateway authGateway;
  late ApiDiscoveryRepository repository;
  final requestBodies = <String, String>{};
  final requests = <String, HttpRequest>{};
  const profileJson = <String, Object>{
    'id': 'user-2',
    'username': 'nearby.person',
    'name': 'Nearby Person',
    'initials': 'NP',
    'occupation': 'Designer',
    'interests': ['Art', 'Travel', 'Music'],
    'sharedInterestCount': 2,
    'hasActiveStory': false,
    'verified': true,
    'isFriend': false,
    'isFollowing': false,
  };

  Future<void> respond(
    HttpRequest request,
    int status, [
    Map<String, Object?> body = const {},
  ]) async {
    request.response.statusCode = status;
    if (status != HttpStatus.noContent) {
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
    }
    await request.response.close();
  }

  setUp(() async {
    requestBodies.clear();
    requests.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requests[request.uri.path] = request;
      final body = await utf8.decoder.bind(request).join();
      if (body.isNotEmpty) requestBodies[request.uri.path] = body;
      switch (request.uri.path) {
        case '/v1/me/availability':
          if (request.method == 'PUT') {
            await respond(request, HttpStatus.ok, {
              'mode': 'invisible',
              'pauseUntil': null,
            });
          } else {
            await respond(request, HttpStatus.ok, {
              'mode': 'available',
              'pauseUntil': null,
            });
          }
        case '/v1/presence':
          await respond(request, HttpStatus.noContent);
        case '/v1/discovery/nearby':
          await respond(request, HttpStatus.ok, {
            'profiles': [profileJson],
          });
        case '/v1/discovery/recent':
          if (request.method == 'DELETE') {
            await respond(request, HttpStatus.noContent);
          } else {
            await respond(request, HttpStatus.ok, {
              'profiles': [
                {'profile': profileJson, 'dayLabel': 'Today'},
              ],
            });
          }
        default:
          await respond(request, HttpStatus.notFound, {'error': 'not_found'});
      }
    });
    authGateway = ApiAuthGateway(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      storage: _MemoryTokenStorage(),
    );
    repository = ApiDiscoveryRepository(authGateway, _FixedLocationService());
  });

  tearDown(() async {
    await repository.dispose();
    authGateway.close();
    await server.close(force: true);
  });

  test(
    'uses the API for availability, presence, nearby and recent profiles',
    () async {
      expect(
        (await repository.fetchAvailability()).mode,
        AvailabilityMode.available,
      );

      await repository.sendPresenceHeartbeat();
      final heartbeat = jsonDecode(requestBodies['/v1/presence']!);
      expect(heartbeat, {'lat': 37.7749, 'lng': -122.4194, 'accuracy': 80});

      final nearby = await repository.fetchNearby();
      expect(nearby.single, isA<NearbyProfile>());
      expect(nearby.single.name, 'Nearby Person');

      final recent = await repository.fetchRecent();
      expect(recent.single.profile.id, 'user-2');
      expect(recent.single.dayLabel, 'Today');

      await repository.clearRecent();
      expect(requests['/v1/discovery/recent']?.method, 'DELETE');
    },
  );

  test(
    'changes availability using the API without location in its payload',
    () async {
      await repository.setAvailability(AvailabilityMode.invisible);

      expect(jsonDecode(requestBodies['/v1/me/availability']!), {
        'mode': 'invisible',
      });
      expect(requestBodies['/v1/me/availability'], isNot(contains('lat')));
    },
  );
}
