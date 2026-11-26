import 'package:flutter/foundation.dart';

import 'dart:io';

class AppSession extends ChangeNotifier {
  AppSession() {
    _restoreAgeGate();
  }

  static const _ageGateKey = 'nearbee.age_gate_locked_until';
  bool ageGateLocked = false;
  DateTime? ageGateLockUntil;
  bool authenticated = false;
  bool emailVerified = false;
  int onboardingStep = 0;
  String fullName = '';
  String username = '';
  String bio = '';
  DateTime? dateOfBirth;
  final Set<String> interests = {};
  String occupation = '';
  bool hasProfilePhoto = false;
  bool locationPermissionHandled = false;
  bool mockLocationGranted = false;

  bool get onboarded => authenticated && emailVerified && onboardingStep >= 5;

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
    onboardingStep = 0;
    notifyListeners();
  }

  void startEmailRegistration() {
    authenticated = true;
    emailVerified = false;
    notifyListeners();
  }

  void signIn() {
    authenticated = true;
    emailVerified = true;
    onboardingStep = 0;
    notifyListeners();
  }

  void verifyEmail() {
    emailVerified = true;
    notifyListeners();
  }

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

  void updateProfile({required String name, required String bio}) {
    fullName = name.trim();
    this.bio = bio.trim();
    notifyListeners();
  }

  void finishOnboarding({required bool locationGranted}) {
    locationPermissionHandled = true;
    mockLocationGranted = locationGranted;
    onboardingStep = 5;
    notifyListeners();
  }

  void signOut() {
    authenticated = false;
    emailVerified = false;
    onboardingStep = 0;
    notifyListeners();
  }
}

final appSession = AppSession();
