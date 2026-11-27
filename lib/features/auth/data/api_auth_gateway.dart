import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'auth_gateway.dart';

abstract interface class AuthTokenStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> clear();
}

class SecureAuthTokenStorage implements AuthTokenStorage {
  static const _channel = MethodChannel('nearbee/secure_storage');

  @override
  Future<String?> read(String key) =>
      _channel.invokeMethod<String>('read', {'key': key});

  @override
  Future<void> write(String key, String value) =>
      _channel.invokeMethod<void>('write', {'key': key, 'value': value});

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}

class ApiAuthGateway implements AuthGateway {
  ApiAuthGateway({
    required this._baseUri,
    required this._storage,
    HttpClient? client,
  }) : _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 15);
  }

  static const _accessToken = 'auth.access_token';
  static const _refreshToken = 'auth.refresh_token';
  static const _emailVerified = 'auth.email_verified';
  static const _email = 'auth.email';

  final Uri _baseUri;
  final AuthTokenStorage _storage;
  final HttpClient _client;
  @override
  String? email;

  void close() => _client.close(force: true);

  @override
  Future<bool?> restoreSession() async {
    email = await _storage.read(_email);
    final refreshToken = await _storage.read(_refreshToken);
    if (refreshToken == null) {
      email = null;
      await _storage.clear();
      return null;
    }

    try {
      final response = await _request(
        'POST',
        '/v1/auth/refresh',
        body: {'refreshToken': refreshToken},
      );
      await _saveTokens(response);
      return response['emailVerified'] as bool;
    } on AuthGatewayException catch (error) {
      if (error.message == 'invalid_refresh_token') {
        await _storage.clear();
        email = null;
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<bool> register(String email, String password) async {
    final response = await _request(
      'POST',
      '/v1/auth/register',
      body: {'email': email, 'password': password},
    );
    await _saveTokens(response, email);
    return response['emailVerified'] as bool;
  }

  @override
  Future<bool> login(String email, String password) async {
    final response = await _request(
      'POST',
      '/v1/auth/login',
      body: {'email': email, 'password': password},
    );
    await _saveTokens(response, email);
    return response['emailVerified'] as bool;
  }

  @override
  Future<void> verifyEmail(String code) async {
    final response = await _request(
      'POST',
      '/v1/auth/verify-email',
      body: {'code': code},
      authenticated: true,
    );
    await _storage.write(_accessToken, response['accessToken'] as String);
    await _storage.write(_emailVerified, 'true');
  }

  @override
  Future<void> resendVerification(String email) async {
    await _request(
      'POST',
      '/v1/auth/resend-verification',
      body: {'email': email},
    );
  }

  @override
  Future<AuthProfile?> loadProfile() async {
    try {
      final response = await _request(
        'GET',
        '/v1/me/profile',
        authenticated: true,
      );
      return AuthProfile.fromJson(response);
    } on AuthGatewayException catch (error) {
      if (error.message == 'profile_not_found') return null;
      rethrow;
    }
  }

  @override
  Future<void> saveProfile(AuthProfile profile) async {
    await _request(
      'PUT',
      '/v1/me/profile',
      body: profile.toJson(),
      authenticated: true,
    );
  }

  Future<Map<String, dynamic>> authenticatedRequest(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) => _request(method, path, body: body, authenticated: true);

  @override
  Future<void> logout() async {
    final accessToken = await _storage.read(_accessToken);
    final refreshToken = await _storage.read(_refreshToken);
    if (accessToken != null && refreshToken != null) {
      try {
        await _request(
          'POST',
          '/v1/auth/logout',
          body: {'refreshToken': refreshToken},
          accessToken: accessToken,
        );
      } finally {
        await _storage.clear();
        email = null;
      }
    } else {
      await _storage.clear();
      email = null;
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
    String? accessToken,
  }) async {
    String? token = accessToken;
    if (authenticated) {
      token ??= await _storage.read(_accessToken);
      if (token == null) {
        throw const AuthGatewayException('authentication_required');
      }
    }
    final response = await _send(method, path, body, token);
    if (response.statusCode == HttpStatus.unauthorized &&
        authenticated &&
        accessToken == null) {
      await response.drain<void>();
      final refreshToken = await _storage.read(_refreshToken);
      if (refreshToken == null) {
        await _storage.clear();
        throw const AuthGatewayException('invalid_access_token');
      }
      late final Map<String, dynamic> refreshed;
      try {
        refreshed = await _request(
          'POST',
          '/v1/auth/refresh',
          body: {'refreshToken': refreshToken},
        );
      } on AuthGatewayException catch (error) {
        if (error.message == 'invalid_refresh_token') {
          await _storage.clear();
          email = null;
        }
        rethrow;
      }
      await _saveTokens(refreshed);
      return _checkedResponse(
        await _send(method, path, body, refreshed['accessToken'] as String),
      );
    }
    return _checkedResponse(response);
  }

  Future<HttpClientResponse> _send(
    String method,
    String path,
    Map<String, Object?>? body,
    String? accessToken,
  ) async {
    final request = await _client.openUrl(method, _baseUri.resolve(path));
    if (body != null) {
      request.headers.contentType = ContentType.json;
    }
    if (accessToken != null) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );
    }
    if (body != null) request.write(jsonEncode(body));
    return request.close().timeout(const Duration(seconds: 20));
  }

  Future<Map<String, dynamic>> _checkedResponse(
    HttpClientResponse response,
  ) async {
    final text = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 20));
    final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final code = decoded is Map<String, dynamic>
          ? decoded['error'] as String? ?? 'request_failed'
          : 'request_failed';
      throw AuthGatewayException(code);
    }
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }

  Future<void> _saveTokens(
    Map<String, dynamic> response, [
    String? userEmail,
  ]) async {
    await _storage.write(_accessToken, response['accessToken'] as String);
    await _storage.write(_refreshToken, response['refreshToken'] as String);
    await _storage.write(
      _emailVerified,
      (response['emailVerified'] as bool).toString(),
    );
    if (userEmail != null) {
      email = userEmail.trim().toLowerCase();
      await _storage.write(_email, email!);
    }
  }
}
