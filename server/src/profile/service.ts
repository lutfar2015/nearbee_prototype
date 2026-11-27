import type { Pool } from 'pg';
import type { AuthPrincipal } from '../auth/store.js';
import type { ProfileInput, UserProfile } from './model.js';

export class ProfileError extends Error {
  constructor(
    readonly statusCode: number,
    readonly code: string,
  ) {
    super(code);
  }
}

interface ProfileRow {
  user_id: string;
  username: string;
  full_name: string;
  date_of_birth: string;
  gender: string | null;
  show_gender: boolean;
  occupation: string | null;
  bio: string;
  avatar_url: string | null;
  avatar_blurhash: string | null;
  cover_url: string | null;
  interests: string[];
  social_links: Record<string, string>;
}

const profileSelect = `
  SELECT p.user_id, p.username, p.full_name,
         to_char(p.date_of_birth, 'YYYY-MM-DD') AS date_of_birth,
         p.gender, p.show_gender, p.occupation, p.bio,
         p.avatar_url, p.avatar_blurhash, p.cover_url,
         ARRAY(
           SELECT i.interest_label FROM profile_interests i
           WHERE i.user_id = p.user_id ORDER BY i.position
         ) AS interests,
         COALESCE(
           (SELECT jsonb_object_agg(s.platform, s.handle)
            FROM profile_social_links s WHERE s.user_id = p.user_id),
           '{}'::jsonb
         ) AS social_links
  FROM user_profiles p
`;

function mapProfile(row: ProfileRow): UserProfile {
  return {
    userId: row.user_id,
    username: row.username,
    fullName: row.full_name,
    dateOfBirth: row.date_of_birth,
    gender: row.gender ?? undefined,
    showGender: row.show_gender,
    occupation: row.occupation ?? undefined,
    bio: row.bio,
    avatarUrl: row.avatar_url,
    avatarBlurhash: row.avatar_blurhash,
    coverUrl: row.cover_url,
    interests: row.interests,
    socialLinks: row.social_links as ProfileInput['socialLinks'],
  };
}

export class ProfileService {
  constructor(private readonly pool: Pool) {}

  async getMyProfile(userId: string): Promise<UserProfile | null> {
    const result = await this.pool.query<ProfileRow>(
      `${profileSelect}
       WHERE p.user_id = $1`,
      [userId],
    );
    return result.rows[0] ? mapProfile(result.rows[0]) : null;
  }

  async saveOnboardingProfile(
    principal: AuthPrincipal,
    input: ProfileInput,
  ): Promise<UserProfile> {
    if (!principal.emailVerified) {
      throw new ProfileError(403, 'email_verification_required');
    }

    const profile = validateProfile(input);
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const current = await client.query<{
        username: string;
        username_changed_at: Date;
      }>(
        `SELECT username, username_changed_at
         FROM user_profiles WHERE user_id = $1 FOR UPDATE`,
        [principal.id],
      );
      const existing = current.rows[0];
      if (
        existing &&
        existing.username !== profile.username &&
        Date.now() - existing.username_changed_at.getTime() <
          14 * 24 * 60 * 60 * 1000
      ) {
        throw new ProfileError(409, 'username_change_cooldown');
      }

      await client.query(
        `INSERT INTO user_profiles
           (user_id, username, full_name, date_of_birth, gender, show_gender,
            occupation, bio, username_changed_at)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, now())
         ON CONFLICT (user_id) DO UPDATE SET
           username = EXCLUDED.username,
           full_name = EXCLUDED.full_name,
           date_of_birth = EXCLUDED.date_of_birth,
           gender = EXCLUDED.gender,
           show_gender = EXCLUDED.show_gender,
           occupation = EXCLUDED.occupation,
           bio = EXCLUDED.bio,
           username_changed_at = CASE
             WHEN user_profiles.username IS DISTINCT FROM EXCLUDED.username
               THEN now()
             ELSE user_profiles.username_changed_at
           END,
           updated_at = now()`,
        [
          principal.id,
          profile.username,
          profile.fullName,
          profile.dateOfBirth,
          profile.gender ?? null,
          profile.showGender,
          profile.occupation ?? null,
          profile.bio,
        ],
      );

      await client.query('DELETE FROM profile_interests WHERE user_id = $1', [
        principal.id,
      ]);
      for (const [position, interest] of profile.interests.entries()) {
        await client.query(
          `INSERT INTO profile_interests (user_id, interest_label, position)
           VALUES ($1, $2, $3)`,
          [principal.id, interest, position],
        );
      }

      await client.query('DELETE FROM profile_social_links WHERE user_id = $1', [
        principal.id,
      ]);
      for (const [platform, handle] of Object.entries(profile.socialLinks)) {
        if (!handle) continue;
        await client.query(
          `INSERT INTO profile_social_links (user_id, platform, handle)
           VALUES ($1, $2, $3)`,
          [principal.id, platform, handle],
        );
      }
      await client.query('COMMIT');

      const saved = await this.getMyProfile(principal.id);
      if (!saved) throw new ProfileError(500, 'profile_save_failed');
      return saved;
    } catch (error) {
      await client.query('ROLLBACK');
      if (
        typeof error === 'object' &&
        error !== null &&
        'code' in error &&
        error.code === '23505'
      ) {
        throw new ProfileError(409, 'username_taken');
      }
      throw error;
    } finally {
      client.release();
    }
  }
}

export function validateProfile(input: ProfileInput): ProfileInput {
  const username = input.username.trim().toLowerCase();
  if (!/^(?!.*[._]{2})[a-z0-9._]{3,30}$/.test(username)) {
    throw new ProfileError(400, 'invalid_username');
  }

  const fullName = input.fullName.trim();
  if (fullName.length < 2 || fullName.length > 50) {
    throw new ProfileError(400, 'invalid_full_name');
  }
  const dateOfBirth = parseDate(input.dateOfBirth);
  if (!isAdult(dateOfBirth)) throw new ProfileError(403, 'age_restriction');

  const interests = input.interests.map((value) => value.trim());
  const uniqueInterests = new Set(interests.map((value) => value.toLowerCase()));
  if (
    interests.length < 3 ||
    interests.length > 10 ||
    uniqueInterests.size !== interests.length ||
    interests.some((value) => value.length < 1 || value.length > 40)
  ) {
    throw new ProfileError(400, 'invalid_interests');
  }

  const occupation = input.occupation?.trim();
  if (occupation && occupation.length > 40) {
    throw new ProfileError(400, 'invalid_occupation');
  }
  const bio = input.bio.trim();
  if (bio.length > 150) throw new ProfileError(400, 'invalid_bio');

  const socialLinks = {} as ProfileInput['socialLinks'];
  for (const [platform, rawHandle] of Object.entries(input.socialLinks)) {
    const handle = rawHandle?.trim();
    if (!handle) continue;
    if (
      !['instagram', 'tiktok', 'facebook', 'x'].includes(platform) ||
      !/^[A-Za-z0-9._]{1,30}$/.test(handle)
    ) {
      throw new ProfileError(400, 'invalid_social_link');
    }
    socialLinks[platform as keyof typeof socialLinks] = handle;
  }

  return {
    ...input,
    username,
    fullName,
    dateOfBirth: dateOfBirth.toISOString().slice(0, 10),
    gender: input.gender?.trim() || undefined,
    occupation: occupation || undefined,
    bio,
    interests,
    socialLinks,
  };
}

function parseDate(value: string): Date {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new ProfileError(400, 'invalid_date_of_birth');
  }
  const date = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value) {
    throw new ProfileError(400, 'invalid_date_of_birth');
  }
  return date;
}

export function isAdult(dateOfBirth: Date, now = new Date()): boolean {
  const cutoff = new Date(
    Date.UTC(now.getUTCFullYear() - 18, now.getUTCMonth(), now.getUTCDate()),
  );
  return dateOfBirth.getTime() <= cutoff.getTime();
}
