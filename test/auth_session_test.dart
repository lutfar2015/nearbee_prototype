import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/features/auth/data/auth_gateway.dart';
import 'package:nearbee/features/auth/domain/app_session.dart';

class _RestoredGateway implements AuthGateway {
  @override
  String? get email => 'returning@example.test';

  @override
  Future<bool?> restoreSession() async => true;

  @override
  Future<AuthProfile?> loadProfile() async => const AuthProfile(
    username: 'returning.person',
    fullName: 'Returning Person',
    dateOfBirth: '1995-04-03',
    occupation: 'Designer',
    bio: 'A short bio',
    interests: ['Music', 'Art', 'Travel'],
    socialLinks: {'instagram': 'returning.person'},
  );

  @override
  Future<void> saveProfile(AuthProfile profile) async {}

  @override
  Future<bool> register(String email, String password) async => false;

  @override
  Future<bool> login(String email, String password) async => true;

  @override
  Future<void> verifyEmail(String code) async {}

  @override
  Future<void> resendVerification(String email) async {}

  @override
  Future<void> logout() async {}
}

void main() {
  test('restores verified user and profile into onboarded session', () async {
    final session = AppSession(authGateway: _RestoredGateway());

    await session.ready;

    expect(session.authenticated, isTrue);
    expect(session.emailVerified, isTrue);
    expect(session.email, 'returning@example.test');
    expect(session.onboarded, isTrue);
    expect(session.fullName, 'Returning Person');
    expect(session.interests, {'Music', 'Art', 'Travel'});
    expect(session.socialLinks, {'instagram': 'returning.person'});

    await session.signOut();
    await session.signIn('returning@example.test', 'a-long-test-password');

    expect(session.onboarded, isTrue);
    expect(session.username, 'returning.person');
  });
}
