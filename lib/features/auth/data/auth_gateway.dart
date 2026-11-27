abstract interface class AuthGateway {
  String? get email;
  Future<bool?> restoreSession();
  Future<AuthProfile?> loadProfile();
  Future<void> saveProfile(AuthProfile profile);
  Future<bool> register(String email, String password);
  Future<bool> login(String email, String password);
  Future<void> verifyEmail(String code);
  Future<void> resendVerification(String email);
  Future<void> logout();
}

class AuthProfile {
  const AuthProfile({
    required this.username,
    required this.fullName,
    required this.dateOfBirth,
    required this.occupation,
    required this.bio,
    required this.interests,
    required this.socialLinks,
    this.gender,
    this.showGender = false,
  });

  final String username;
  final String fullName;
  final String dateOfBirth;
  final String occupation;
  final String bio;
  final List<String> interests;
  final Map<String, String> socialLinks;
  final String? gender;
  final bool showGender;

  factory AuthProfile.fromJson(Map<String, dynamic> json) => AuthProfile(
    username: json['username'] as String,
    fullName: json['fullName'] as String,
    dateOfBirth: json['dateOfBirth'] as String,
    occupation: json['occupation'] as String? ?? '',
    bio: json['bio'] as String? ?? '',
    interests: (json['interests'] as List<dynamic>).cast<String>(),
    socialLinks: (json['socialLinks'] as Map<String, dynamic>).map(
      (key, value) => MapEntry(key, value as String),
    ),
    gender: json['gender'] as String?,
    showGender: json['showGender'] as bool? ?? false,
  );

  Map<String, Object> toJson() => {
    'username': username,
    'fullName': fullName,
    'dateOfBirth': dateOfBirth,
    'occupation': occupation,
    'bio': bio,
    'interests': interests,
    'socialLinks': socialLinks,
    'gender': ?gender,
    'showGender': showGender,
  };
}

class AuthGatewayException implements Exception {
  const AuthGatewayException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MockAuthGateway implements AuthGateway {
  AuthProfile? _profile;
  @override
  String? email;

  @override
  Future<bool?> restoreSession() async => null;

  @override
  Future<AuthProfile?> loadProfile() async => _profile;

  @override
  Future<void> saveProfile(AuthProfile profile) async {
    _profile = profile;
  }

  @override
  Future<bool> register(String email, String password) async {
    this.email = email.trim().toLowerCase();
    return false;
  }

  @override
  Future<bool> login(String email, String password) async {
    this.email = email.trim().toLowerCase();
    return true;
  }

  @override
  Future<void> verifyEmail(String code) async {
    if (code.length != 6 || int.tryParse(code) == null) {
      throw const AuthGatewayException('invalid_or_expired_code');
    }
  }

  @override
  Future<void> resendVerification(String email) async {}

  @override
  Future<void> logout() async {
    email = null;
    _profile = null;
  }
}

class UnavailableAuthGateway implements AuthGateway {
  const UnavailableAuthGateway();

  @override
  String? get email => null;

  @override
  Future<bool?> restoreSession() async => null;

  @override
  Future<AuthProfile?> loadProfile() => _throw();

  @override
  Future<void> saveProfile(AuthProfile profile) => _throw();

  @override
  Future<bool> register(String email, String password) => _throw();

  @override
  Future<bool> login(String email, String password) => _throw();

  @override
  Future<void> verifyEmail(String code) => _throw();

  @override
  Future<void> resendVerification(String email) => _throw();

  @override
  Future<void> logout() => _throw();

  Future<T> _throw<T>() async => throw const AuthGatewayException(
    'Authentication is not configured for this build.',
  );
}
