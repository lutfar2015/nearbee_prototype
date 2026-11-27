import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { Pool } from 'pg';

import { hashRefreshToken, hashVerificationCode } from '../src/auth/crypto.js';
import { PostgresAuthStore } from '../src/auth/store.js';
import { ProfileError, ProfileService } from '../src/profile/service.js';
import { PostgresDiscoveryStore } from '../src/discovery/store.js';

const databaseUrl = process.env.TEST_DATABASE_URL;
const integration = describe.skipIf(!databaseUrl);

integration('PostgreSQL identity and profile persistence', () => {
  const pool = new Pool({ connectionString: databaseUrl });
  const authStore = new PostgresAuthStore(pool);
  const profiles = new ProfileService(pool);
  const discovery = new PostgresDiscoveryStore(pool);
  let userId = '';
  let nearbyUserId = '';
  const email = `integration-${randomUUID()}@example.test`;
  const verificationCode = '246810';
  const pepper = 'integration-otp-pepper-with-more-than-32-characters';

  beforeAll(async () => {
    await pool.query('SELECT 1');
  });

  afterAll(async () => {
    if (nearbyUserId) {
      await pool.query('DELETE FROM app_users WHERE id = $1', [nearbyUserId]);
    }
    if (userId) await pool.query('DELETE FROM app_users WHERE id = $1', [userId]);
    await pool.end();
  });

  it('creates an account, verifies email and rotates/revokes its session', async () => {
    const account = await authStore.createPendingAccount(
      email,
      'test-password-hash',
      hashVerificationCode(email, verificationCode, pepper),
      new Date(Date.now() + 10 * 60 * 1000),
    );
    if (!account) throw new Error('Test account was not created');
    expect(account).toMatchObject({ email, emailVerified: false });
    userId = account.id;
    expect(
      await authStore.verifyEmailCode(
        userId,
        hashVerificationCode(email, verificationCode, pepper),
      ),
    ).toBe(true);

    const oldTokenHash = hashRefreshToken('old-integration-refresh-token');
    const nextTokenHash = hashRefreshToken('next-integration-refresh-token');
    const sessionId = await authStore.createSession(
      userId,
      oldTokenHash,
      new Date(Date.now() + 60_000),
    );
    expect(await authStore.isSessionActive(userId, sessionId)).toBe(true);

    const rotated = await authStore.rotateSession(
      oldTokenHash,
      nextTokenHash,
      new Date(Date.now() + 60_000),
    );
    if (!rotated) throw new Error('Refresh session was not rotated');
    expect(rotated).toMatchObject({
      id: userId,
      email,
      emailVerified: true,
    });
    expect(await authStore.isSessionActive(userId, sessionId)).toBe(false);
    await authStore.revokeSession(userId, rotated.sessionId, nextTokenHash);
    expect(await authStore.isSessionActive(userId, rotated.sessionId)).toBe(
      false,
    );
  });

  it('persists and reads back a profile with ordered interests and social handles', async () => {
    const profile = await profiles.saveOnboardingProfile(
      {
        id: userId,
        email,
        emailVerified: true,
        sessionId: randomUUID(),
      },
      {
        username: 'integration.profile',
        fullName: 'Integration Profile',
        dateOfBirth: '2000-01-01',
        showGender: false,
        bio: '',
        interests: ['Travel', 'Music', 'Art'],
        socialLinks: { instagram: 'integration.profile' },
      },
    );

    expect(profile).toMatchObject({
      userId,
      username: 'integration.profile',
      interests: ['Travel', 'Music', 'Art'],
      socialLinks: { instagram: 'integration.profile' },
    });
    await expect(profiles.getMyProfile(userId)).resolves.toEqual(profile);
    await expect(
      profiles.saveOnboardingProfile(
        {
          id: userId,
          email,
          emailVerified: true,
          sessionId: randomUUID(),
        },
        {
          username: 'changed.name',
          fullName: 'Integration Profile',
          dateOfBirth: '2000-01-01',
          showGender: false,
          bio: '',
          interests: ['Travel', 'Music', 'Art'],
          socialLinks: {},
        },
      ),
    ).rejects.toBeInstanceOf(ProfileError);
  });

  it('stores viewer-only day history and suppresses blocked profiles', async () => {
    const nearbyEmail = `nearby-${randomUUID()}@example.test`;
    const nearbyAccount = await authStore.createPendingAccount(
      nearbyEmail,
      'test-password-hash',
      hashVerificationCode(nearbyEmail, verificationCode, pepper),
      new Date(Date.now() + 10 * 60 * 1000),
    );
    if (!nearbyAccount) throw new Error('Nearby test account was not created');
    nearbyUserId = nearbyAccount.id;
    await pool.query(
      'UPDATE app_users SET email_verified_at = now() WHERE id = $1',
      [nearbyUserId],
    );
    await profiles.saveOnboardingProfile(
      {
        id: nearbyUserId,
        email: nearbyEmail,
        emailVerified: true,
        sessionId: randomUUID(),
      },
      {
        username: `nearby.${nearbyUserId.slice(0, 8)}`,
        fullName: 'Nearby Test',
        dateOfBirth: '2000-01-01',
        showGender: false,
        bio: '',
        interests: ['Travel', 'Music', 'Art'],
        socialLinks: {},
      },
    );
    await pool.query('UPDATE user_profiles SET avatar_url = $2 WHERE user_id = $1', [
      nearbyUserId,
      'https://cdn.example.test/avatar.webp',
    ]);
    await discovery.setAvailability(userId, {
      mode: 'available',
      pauseUntil: null,
    });
    await discovery.setAvailability(nearbyUserId, {
      mode: 'available',
      pauseUntil: null,
    });

    const eligible = await discovery.getEligibleProfiles(userId, [nearbyUserId]);
    expect(eligible).toHaveLength(1);
    expect(Object.keys(eligible[0] ?? {})).not.toContain('latitude');
    expect(Object.keys(eligible[0] ?? {})).not.toContain('longitude');

    await discovery.recordRecentlyNearby(userId, [nearbyUserId]);
    await expect(discovery.listRecentlyNearby(userId)).resolves.toMatchObject([
      { profile: { id: nearbyUserId }, dayLabel: 'Today' },
    ]);
    await expect(discovery.listRecentlyNearby(nearbyUserId)).resolves.toEqual(
      [],
    );

    await pool.query(
      'INSERT INTO user_blocks (blocker_id, blocked_id) VALUES ($1, $2)',
      [nearbyUserId, userId],
    );
    await expect(
      discovery.getEligibleProfiles(userId, [nearbyUserId]),
    ).resolves.toEqual([]);
    await expect(discovery.listRecentlyNearby(userId)).resolves.toEqual([]);
    await discovery.clearRecentlyNearby(userId);
  });
});
