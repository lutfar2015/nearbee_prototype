import { describe, expect, it } from 'vitest';

import { hashPassword, verifyPassword } from '../src/auth/crypto.js';
import { AuthError, AuthService, normalizeEmail } from '../src/auth/service.js';
import { MemoryAuthMailer, MemoryAuthStore, authConfig } from './auth-fixtures.js';

function createAuth() {
  const store = new MemoryAuthStore();
  const mailer = new MemoryAuthMailer();
  return { auth: new AuthService(authConfig, store, mailer), store, mailer };
}

describe('password credentials', () => {
  it('uses a salted password hash and verifies only the matching password', async () => {
    const first = await hashPassword('correct horse battery');
    const second = await hashPassword('correct horse battery');

    expect(first).not.toBe(second);
    await expect(verifyPassword('correct horse battery', first)).resolves.toBe(
      true,
    );
    await expect(verifyPassword('wrong password', first)).resolves.toBe(false);
    await expect(verifyPassword('anything', 'invalid')).resolves.toBe(false);
  });
});

describe('AuthService', () => {
  it('registers, verifies, logs in, rotates refresh tokens, and revokes sessions', async () => {
    const { auth, mailer } = createAuth();
    const registered = await auth.register(
      '  PERSON@Example.Test ',
      'a-secure-password',
    );

    expect(registered.emailVerified).toBe(false);
    expect(mailer.sent).toHaveLength(1);
    expect(mailer.sent[0]!.email).toBe('person@example.test');

    const unverified = await auth.authenticate(registered.accessToken);
    expect(unverified.emailVerified).toBe(false);
    const verifiedAccessToken = await auth.verifyEmail(
      unverified.id,
      unverified.sessionId,
      unverified.email,
      mailer.sent[0]!.code,
    );
    await expect(auth.authenticate(verifiedAccessToken)).resolves.toMatchObject({
      emailVerified: true,
    });

    const login = await auth.login('PERSON@example.test', 'a-secure-password');
    expect(login.emailVerified).toBe(true);
    await expect(
      auth.login('person@example.test', 'incorrect-password'),
    ).rejects.toMatchObject({ statusCode: 401, code: 'invalid_credentials' });

    const rotated = await auth.refresh(login.refreshToken);
    await expect(auth.refresh(login.refreshToken)).rejects.toMatchObject({
      statusCode: 401,
      code: 'invalid_refresh_token',
    });
    await expect(auth.authenticate(login.accessToken)).rejects.toMatchObject({
      statusCode: 401,
    });
    await expect(auth.authenticate(rotated.accessToken)).resolves.toMatchObject({
      emailVerified: true,
    });

    const active = await auth.authenticate(rotated.accessToken);
    await auth.logout(active.id, active.sessionId, rotated.refreshToken);
    await expect(auth.authenticate(rotated.accessToken)).rejects.toMatchObject({
      statusCode: 401,
    });
  });

  it('rejects duplicate registration and invalid verification codes', async () => {
    const { auth, mailer } = createAuth();
    const registered = await auth.register('person@example.test', 'a-secure-password');
    await expect(
      auth.register('person@example.test', 'another-secure-password'),
    ).rejects.toMatchObject({ statusCode: 409, code: 'email_exists' });

    const principal = await auth.authenticate(registered.accessToken);
    await expect(
      auth.verifyEmail(principal.id, principal.sessionId, principal.email, '000000'),
    ).rejects.toMatchObject({ statusCode: 400, code: 'invalid_or_expired_code' });
    expect(mailer.sent).toHaveLength(1);
  });
});

describe('email normalization', () => {
  it('trims whitespace and normalizes case', () => {
    expect(normalizeEmail('  Person@Example.Test ')).toBe('person@example.test');
  });

  it('uses a typed auth error for invalid credentials', () => {
    const error = new AuthError(401, 'invalid_credentials');
    expect(error).toBeInstanceOf(Error);
    expect(error.code).toBe('invalid_credentials');
  });
});
