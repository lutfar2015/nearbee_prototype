import { describe, expect, it } from 'vitest';

import { ProfileError, isAdult, validateProfile } from './service.js';
import type { ProfileInput } from './model.js';

const validProfile: ProfileInput = {
  username: '  sample.person ',
  fullName: ' Sample Person ',
  dateOfBirth: '2000-01-01',
  showGender: false,
  occupation: 'Designer',
  bio: 'A short bio',
  interests: ['Design', 'Coffee', 'Travel'],
  socialLinks: { instagram: 'sample.person' },
};

describe('profile validation', () => {
  it('normalizes profile identity and accepts an eligible profile', () => {
    expect(validateProfile(validProfile)).toMatchObject({
      username: 'sample.person',
      fullName: 'Sample Person',
      dateOfBirth: '2000-01-01',
      interests: ['Design', 'Coffee', 'Travel'],
      socialLinks: { instagram: 'sample.person' },
    });
  });

  it('requires the user to be at least 18 on the server', () => {
    expect(
      isAdult(new Date('2008-11-28T00:00:00.000Z'), new Date('2026-11-27T23:59:59Z')),
    ).toBe(false);
    expect(
      isAdult(new Date('2008-11-27T00:00:00.000Z'), new Date('2026-11-27T23:59:59Z')),
    ).toBe(true);
    expect(() =>
      validateProfile({ ...validProfile, dateOfBirth: '2009-01-01' }),
    ).toThrowError(new ProfileError(403, 'age_restriction'));
  });

  it('rejects invalid usernames, duplicate interests, and malformed social handles', () => {
    expect(() =>
      validateProfile({ ...validProfile, username: 'bad..name' }),
    ).toThrowError(new ProfileError(400, 'invalid_username'));
    expect(() =>
      validateProfile({
        ...validProfile,
        interests: ['Music', 'music', 'Travel'],
      }),
    ).toThrowError(new ProfileError(400, 'invalid_interests'));
    expect(() =>
      validateProfile({
        ...validProfile,
        socialLinks: { instagram: 'https://not-a-handle' },
      }),
    ).toThrowError(new ProfileError(400, 'invalid_social_link'));
  });

  it('rejects malformed or impossible calendar dates', () => {
    expect(() =>
      validateProfile({ ...validProfile, dateOfBirth: '2000-02-30' }),
    ).toThrowError(new ProfileError(400, 'invalid_date_of_birth'));
  });
});
