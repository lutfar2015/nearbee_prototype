import 'package:flutter/foundation.dart';

import 'dart:io';

import '../data/api_auth_gateway.dart';
import '../data/auth_gateway.dart';
import '../../../core/location/nearby_location.dart';

class AppSession extends ChangeNotifier {
  AppSession({AuthGateway? authGateway})
    : authGateway = authGateway ?? _defaultAuthGateway() {
    _restoreAgeGate();
    ready = _restoreSession();
  }

  final AuthGateway authGateway;
  final NearbyLocationService _locationService = NearbyLocationService();
  late final Future<void> ready;
  static const _ageGateKey = 'nearbee.age_gate_locked_until';
  bool ageGateLocked = false;
  DateTime? ageGateLockUntil;
  bool authenticated = false;
  bool emailVerified = false;
  String email = '';
  int onboardingStep = 0;
  String fullName = '';
  String username = '';
  String bio = '';
  String? gender;
  bool showGender = false;
  DateTime? dateOfBirth;
  final Set<String> interests = {};
  String occupation = '';
  final Map<String, String> socialLinks = {};
  bool hasProfilePhoto = false;
  bool locationPermissionHandled = false;
  bool mockLocationGranted = false;
  bool authRestoreFailed = false;

  bool get onboarded => authenticated && emailVerified && onboardingStep >= 5;

  static AuthGateway _defaultAuthGateway() {
    const apiBaseUrl = String.fromEnvironment('NEARBEE_API_BASE_URL');
    if (apiBaseUrl.isNotEmpty) {
      final uri = Uri.tryParse(apiBaseUrl);
      if (uri == null ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment ||
          (uri.path.isNotEmpty && uri.path != '/')) {
        throw StateError('NEARBEE_API_BASE_URL must be an API origin.');
      }
      if (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http')) {
        throw StateError(
          'NEARBEE_API_BASE_URL must use HTTPS except for local debug HTTP.',
        );
      }
      return ApiAuthGateway(baseUri: uri, storage: SecureAuthTokenStorage());
    }
    if (kDebugMode) return MockAuthGateway();
    return const UnavailableAuthGateway();
  }

  Future<void> _restoreSession() async {
    try {
      final restoredEmailVerified = await authGateway.restoreSession();
      if (restoredEmailVerified != null) {
        authRestoreFailed = false;
        authenticated = true;
        emailVerified = restoredEmailVerified;
        email = authGateway.email ?? '';
        if (restoredEmailVerified) {
          final profile = await authGateway.loadProfile();
          if (profile != null) {
            _applyProfile(profile);
            if (authGateway is ApiAuthGateway) {
              locationPermissionHandled = true;
              mockLocationGranted = await _locationService.hasPermission();
            }
          }
        }
      }
    } catch (error) {
      authRestoreFailed = true;
      authenticated = false;
      emailVerified = false;
      email = '';
      onboardingStep = 0;
    } finally {
      notifyListeners();
    }
  }

  Future<void> _restoreAgeGate() async {
    final file = File('${Directory.systemTemp.path}/$_ageGateKey');
    if (!await file.exists()) return;
    final timestamp = int.tryParse(await file.readAsString());
    if (timestamp == null) {
      await file.delete();
      return;
    }
    final lockUntil = DateTime.fromMillisecondsSinceEpoch(timestamp);
    if (lockUntil.isAfter(DateTime.now())) {
      ageGateLocked = true;
      ageGateLockUntil = lockUntil;
      notifyListeners();
    } else {
      await file.delete();
    }
  }

  Future<void> rejectUnderageAttempt() async {
    final lockUntil = DateTime.now().add(const Duration(hours: 24));
    final file = File('${Directory.systemTemp.path}/$_ageGateKey');
    await file.writeAsString(lockUntil.millisecondsSinceEpoch.toString());
    ageGateLocked = true;
    ageGateLockUntil = lockUntil;
    authenticated = false;
    emailVerified = false;
    email = '';
    onboardingStep = 0;
    fullName = '';
    username = '';
    bio = '';
    gender = null;
    showGender = false;
    dateOfBirth = null;
    interests.clear();
    occupation = '';
    socialLinks.clear();
    hasProfilePhoto = false;
    locationPermissionHandled = false;
    mockLocationGranted = false;
    notifyListeners();
    await authGateway.logout();
  }

  Future<void> register(String email, String password) async {
    final verified = await authGateway.register(email, password);
    authRestoreFailed = false;
    authenticated = true;
    this.email = authGateway.email ?? email.trim().toLowerCase();
    emailVerified = verified;
    onboardingStep = 0;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    final verified = await authGateway.login(email, password);
    final profile = verified ? await authGateway.loadProfile() : null;
    authRestoreFailed = false;
    authenticated = true;
    this.email = authGateway.email ?? email.trim().toLowerCase();
    emailVerified = verified;
    onboardingStep = 0;
    if (profile != null) _applyProfile(profile);
    notifyListeners();
  }

  void _applyProfile(AuthProfile profile) {
    username = profile.username;
    fullName = profile.fullName;
    dateOfBirth = DateTime.tryParse(profile.dateOfBirth);
    occupation = profile.occupation;
    bio = profile.bio;
    gender = profile.gender;
    showGender = profile.showGender;
    interests
      ..clear()
      ..addAll(profile.interests);
    socialLinks
      ..clear()
      ..addAll(profile.socialLinks);
    onboardingStep = 5;
  }

  Future<void> verifyEmail(String code) async {
    await authGateway.verifyEmail(code);
    emailVerified = true;
    notifyListeners();
  }

  Future<void> resendVerification(String email) =>
      authGateway.resendVerification(email);

  Future<bool> requestLocationPermission() async {
    final granted = authGateway is MockAuthGateway
        ? true
        : authGateway is ApiAuthGateway
        ? await _locationService.requestPermission()
        : false;
    locationPermissionHandled = true;
    mockLocationGranted = granted;
    notifyListeners();
    return granted;
  }

  Future<bool> refreshLocationPermission() async {
    final granted = authGateway is ApiAuthGateway
        ? await _locationService.hasPermission()
        : mockLocationGranted;
    locationPermissionHandled = true;
    mockLocationGranted = granted;
    notifyListeners();
    return granted;
  }

  Future<bool> openLocationSettings() => authGateway is ApiAuthGateway
      ? _locationService.openAppSettings()
      : Future.value(false);

  void saveBasicDetails({
    required String name,
    required String handle,
    required DateTime dob,
  }) {
    fullName = name;
    username = handle;
    dateOfBirth = dob;
    onboardingStep = 1;
    notifyListeners();
  }

  void saveInterests(Iterable<String> values) {
    interests
      ..clear()
      ..addAll(values);
    onboardingStep = 2;
    notifyListeners();
  }

  void saveOccupation(String value) {
    occupation = value;
    onboardingStep = 3;
    notifyListeners();
  }

  void saveProfilePhoto() {
    hasProfilePhoto = true;
    onboardingStep = 4;
    notifyListeners();
  }

  void setProfileBio(String value) {
    bio = value.trim();
  }

  Future<void> updateProfile({
    required String name,
    required String bio,
  }) async {
    final nextName = name.trim();
    final nextBio = bio.trim();
    final dob = dateOfBirth;
    if (dob == null) {
      throw const AuthGatewayException('date_of_birth_required');
    }
    await authGateway.saveProfile(
      AuthProfile(
        username: username,
        fullName: nextName,
        dateOfBirth:
            '${dob.year.toString().padLeft(4, '0')}-'
            '${dob.month.toString().padLeft(2, '0')}-'
            '${dob.day.toString().padLeft(2, '0')}',
        occupation: occupation,
        bio: nextBio,
        interests: interests.toList(),
        socialLinks: Map.unmodifiable(socialLinks),
        gender: gender,
        showGender: showGender,
      ),
    );
    fullName = nextName;
    this.bio = nextBio;
    notifyListeners();
  }

  Future<void> finishOnboarding({required bool locationGranted}) async {
    final dob = dateOfBirth;
    if (dob == null) {
      throw const AuthGatewayException('date_of_birth_required');
    }
    await authGateway.saveProfile(
      AuthProfile(
        username: username,
        fullName: fullName,
        dateOfBirth:
            '${dob.year.toString().padLeft(4, '0')}-'
            '${dob.month.toString().padLeft(2, '0')}-'
            '${dob.day.toString().padLeft(2, '0')}',
        occupation: occupation,
        bio: bio,
        interests: interests.toList(),
        socialLinks: Map.unmodifiable(socialLinks),
        gender: gender,
        showGender: showGender,
      ),
    );
    locationPermissionHandled = true;
    mockLocationGranted = locationGranted;
    onboardingStep = 5;
    notifyListeners();
  }

  Future<void> signOut() async {
    authenticated = false;
    emailVerified = false;
    email = '';
    onboardingStep = 0;
    fullName = '';
    username = '';
    bio = '';
    gender = null;
    showGender = false;
    dateOfBirth = null;
    interests.clear();
    occupation = '';
    socialLinks.clear();
    hasProfilePhoto = false;
    locationPermissionHandled = false;
    mockLocationGranted = false;
    notifyListeners();
    await authGateway.logout();
  }
}

final appSession = AppSession();
