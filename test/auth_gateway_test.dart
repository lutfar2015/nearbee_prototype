import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/features/auth/data/api_auth_gateway.dart';
import 'package:nearbee/features/auth/data/auth_gateway.dart';

class _MemoryTokenStorage implements AuthTokenStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> clear() async => values.clear();
}

void main() {
  test('unconfigured release auth cannot create a mock account', () async {
    await expectLater(
      const UnavailableAuthGateway().register(
        'person@example.test',
        'a-long-test-password',
      ),
      throwsA(isA<AuthGatewayException>()),
    );
  });

  late HttpServer server;
  late _MemoryTokenStorage storage;
  late ApiAuthGateway gateway;
  var rejectRefresh = false;
  final requests = <String, List<HttpRequest>>{};
  final requestBodies = <String, String>{};

  Future<void> respond(
    HttpRequest request,
    int status,
    Map<String, Object?> body,
  ) async {
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await request.response.close();
  }

  setUp(() async {
    requests.clear();
    requestBodies.clear();
    rejectRefresh = false;
    storage = _MemoryTokenStorage();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requests.putIfAbsent(request.uri.path, () => []).add(request);
      final requestBody = await utf8.decoder.bind(request).join();
      if (requestBody.isNotEmpty) requestBodies[request.uri.path] = requestBody;
      switch (request.uri.path) {
        case '/v1/auth/register':
          await respond(request, 201, {
            'accessToken': 'access-1',
            'refreshToken': 'refresh-1',
            'expiresIn': 900,
            'emailVerified': false,
          });
        case '/v1/auth/verify-email':
          await respond(request, 200, {
            'accessToken': 'access-2',
            'emailVerified': true,
          });
        case '/v1/auth/refresh':
          if (rejectRefresh) {
            await respond(request, 401, {'error': 'invalid_refresh_token'});
          } else {
            await respond(request, 200, {
              'accessToken': 'access-refreshed',
              'refreshToken': 'refresh-rotated',
              'expiresIn': 900,
              'emailVerified': true,
            });
          }
        case '/v1/me/profile':
          if (request.method == 'PUT') {
            await respond(request, 200, {
              'userId': 'user-1',
              'username': 'person.one',
              'fullName': 'Person One',
              'dateOfBirth': '2000-01-02',
              'occupation': 'Designer',
              'bio': 'Hello',
              'interests': ['Art', 'Travel', 'Music'],
              'socialLinks': {},
            });
          } else if (request.headers.value(HttpHeaders.authorizationHeader) ==
              'Bearer access-expired') {
            await respond(request, 401, {'error': 'invalid_access_token'});
          } else {
            await respond(request, 200, {
              'userId': 'user-1',
              'username': 'person.one',
              'fullName': 'Person One',
              'dateOfBirth': '2000-01-02',
              'occupation': 'Designer',
              'bio': 'Hello',
              'interests': ['Art', 'Travel', 'Music'],
              'socialLinks': {},
            });
          }
        default:
          await respond(request, 404, {'error': 'not_found'});
      }
    });
    gateway = ApiAuthGateway(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      storage: storage,
    );
  });

  tearDown(() async {
    gateway.close();
    await server.close(force: true);
  });

  test('registration and email verification persist tokens securely', () async {
    await gateway.register('Person@example.test', 'a-long-test-password');

    expect(storage.values['auth.access_token'], 'access-1');
    expect(storage.values['auth.refresh_token'], 'refresh-1');
    expect(storage.values['auth.email'], 'person@example.test');

    await gateway.verifyEmail('123456');
    expect(
      requests['/v1/auth/verify-email']!.single.headers.value(
        HttpHeaders.authorizationHeader,
      ),
      'Bearer access-1',
    );
    expect(storage.values['auth.access_token'], 'access-2');
    expect(storage.values['auth.refresh_token'], 'refresh-1');
    expect(storage.values['auth.email_verified'], 'true');

    await gateway.saveProfile(
      const AuthProfile(
        username: 'person.one',
        fullName: 'Person One',
        dateOfBirth: '2000-01-02',
        occupation: 'Designer',
        bio: 'Hello',
        interests: ['Art', 'Travel', 'Music'],
        socialLinks: {},
      ),
    );
    expect(
      requests['/v1/me/profile']!.single.headers.value(
        HttpHeaders.authorizationHeader,
      ),
      'Bearer access-2',
    );
    final uploadedProfile =
        jsonDecode(requestBodies['/v1/me/profile']!) as Map<String, dynamic>;
    expect(uploadedProfile['username'], 'person.one');
    expect(uploadedProfile['interests'], ['Art', 'Travel', 'Music']);
    expect(
      uploadedProfile.keys,
      isNot(contains(anyOf('latitude', 'longitude', 'coordinates'))),
    );
  });

  test('expired access token is refreshed and profile is restored', () async {
    storage.values.addAll({
      'auth.access_token': 'access-expired',
      'auth.refresh_token': 'refresh-before',
      'auth.email_verified': 'true',
      'auth.email': 'person@example.test',
    });

    final profile = await gateway.loadProfile();

    expect(profile?.username, 'person.one');
    expect(profile?.interests, ['Art', 'Travel', 'Music']);
    expect(storage.values['auth.access_token'], 'access-refreshed');
    expect(storage.values['auth.refresh_token'], 'refresh-rotated');
    expect(requests['/v1/me/profile'], hasLength(2));
    expect(
      requests['/v1/me/profile']!.last.headers.value(
        HttpHeaders.authorizationHeader,
      ),
      'Bearer access-refreshed',
    );
  });

  test('stored refresh token restores and rotates the session', () async {
    storage.values.addAll({
      'auth.refresh_token': 'refresh-before',
      'auth.email': 'person@example.test',
    });
    expect(await gateway.restoreSession(), true);
    expect(storage.values['auth.refresh_token'], 'refresh-rotated');
    expect(gateway.email, 'person@example.test');
  });

  test('rejected refresh token clears stored credentials', () async {
    rejectRefresh = true;
    storage.values.addAll({
      'auth.refresh_token': 'refresh-invalid',
      'auth.email': 'person@example.test',
    });
    expect(await gateway.restoreSession(), isNull);
    expect(storage.values, isEmpty);
    expect(gateway.email, isNull);
  });
}
