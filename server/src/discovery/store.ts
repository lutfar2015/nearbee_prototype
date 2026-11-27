import type { Pool } from 'pg';
import type { CoarseLocation } from './geohash.js';

export type AvailabilityMode = 'available' | 'invisible' | 'paused';

export interface Availability {
  mode: AvailabilityMode;
  pauseUntil: string | null;
}

export interface NearbyProfile {
  id: string;
  username: string;
  name: string;
  initials: string;
  occupation: string;
  interests: string[];
  sharedInterestCount: number;
  hasActiveStory: boolean;
  verified: boolean;
  isFriend: boolean;
  isFollowing: boolean;
}

export interface RecentProfile {
  profile: NearbyProfile;
  dayLabel: 'Today' | 'Yesterday' | 'This week' | 'Earlier';
}

export interface DiscoveryDataStore {
  getAvailability(userId: string): Promise<Availability>;
  setAvailability(userId: string, availability: Availability): Promise<void>;
  getEligibleProfiles(
    viewerId: string,
    userIds: string[],
  ): Promise<NearbyProfile[]>;
  recordRecentlyNearby(viewerId: string, userIds: string[]): Promise<void>;
  listRecentlyNearby(viewerId: string): Promise<RecentProfile[]>;
  clearRecentlyNearby(viewerId: string): Promise<void>;
  flagAnomaly(userId: string, reason: 'impossible_speed'): Promise<void>;
  pruneRecentlyNearby(): Promise<void>;
}

export interface PresenceDataStore {
  consumeHeartbeat(userId: string, now: number): Promise<boolean>;
  updatePresence(
    userId: string,
    location: CoarseLocation,
    now: number,
  ): Promise<'updated' | 'impossible_speed'>;
  searchNearby(
    userId: string,
    radiusMeters: number,
  ): Promise<string[] | null>;
  trackedCandidates(viewerId: string): Promise<string[]>;
  updateVisibility(
    viewerId: string,
    candidateId: string,
    nearby: boolean,
    now: number,
    appearDelayMs: number,
    disappearDelayMs: number,
  ): Promise<boolean>;
  clearPresence(userId: string): Promise<void>;
  sweepExpired(now: number): Promise<void>;
}

interface ProfileRow {
  user_id: string;
  username: string;
  full_name: string;
  occupation: string | null;
  interests: string[];
  shared_interest_count: number;
  verified: boolean;
}

function initials(fullName: string): string {
  return fullName
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0] ?? '')
    .join('')
    .toUpperCase();
}

function mapProfile(row: ProfileRow): NearbyProfile {
  return {
    id: row.user_id,
    username: row.username,
    name: row.full_name,
    initials: initials(row.full_name),
    occupation: row.occupation ?? '',
    interests: row.interests,
    sharedInterestCount: row.shared_interest_count,
    hasActiveStory: false,
    verified: row.verified,
    isFriend: false,
    isFollowing: false,
  };
}

export class PostgresDiscoveryStore implements DiscoveryDataStore {
  constructor(private readonly pool: Pool) {}

  async getAvailability(userId: string): Promise<Availability> {
    const result = await this.pool.query<{
      mode: AvailabilityMode;
      pause_until: Date | null;
    }>(
      `SELECT mode, pause_until
       FROM user_availability WHERE user_id = $1`,
      [userId],
    );
    const row = result.rows[0];
    if (!row) return { mode: 'invisible', pauseUntil: null };
    if (row.mode === 'paused' && row.pause_until && row.pause_until <= new Date()) {
      await this.setAvailability(userId, {
        mode: 'available',
        pauseUntil: null,
      });
      return { mode: 'available', pauseUntil: null };
    }
    return {
      mode: row.mode,
      pauseUntil: row.pause_until?.toISOString() ?? null,
    };
  }

  async setAvailability(
    userId: string,
    availability: Availability,
  ): Promise<void> {
    await this.pool.query(
      `INSERT INTO user_availability (user_id, mode, pause_until)
       VALUES ($1, $2, $3)
       ON CONFLICT (user_id) DO UPDATE SET
         mode = EXCLUDED.mode,
         pause_until = EXCLUDED.pause_until,
         updated_at = now()`,
      [userId, availability.mode, availability.pauseUntil],
    );
  }

  async getEligibleProfiles(
    viewerId: string,
    userIds: string[],
  ): Promise<NearbyProfile[]> {
    if (userIds.length === 0) return [];
    const result = await this.pool.query<ProfileRow>(
      `WITH viewer_interests AS (
         SELECT lower(interest_label) AS interest
         FROM profile_interests WHERE user_id = $1
       )
       SELECT p.user_id, p.username, p.full_name, p.occupation,
              ARRAY(
                SELECT i.interest_label FROM profile_interests i
                WHERE i.user_id = p.user_id ORDER BY i.position
              ) AS interests,
              (SELECT count(*)::int
               FROM profile_interests i
               JOIN viewer_interests v
                 ON v.interest = lower(i.interest_label)
               WHERE i.user_id = p.user_id) AS shared_interest_count,
              (u.email_verified_at IS NOT NULL) AS verified
       FROM app_users u
       JOIN user_profiles p ON p.user_id = u.id
       JOIN user_availability a ON a.user_id = u.id
       WHERE u.id = ANY($2::uuid[])
         AND u.id <> $1
         AND u.email_verified_at IS NOT NULL
         AND p.avatar_url IS NOT NULL
         AND a.mode = 'available'
         AND (a.pause_until IS NULL OR a.pause_until > now())
         AND (SELECT count(*) FROM profile_interests i
              WHERE i.user_id = u.id) >= 3
         AND NOT EXISTS (
           SELECT 1 FROM user_blocks b
           WHERE (b.blocker_id = $1 AND b.blocked_id = u.id)
              OR (b.blocker_id = u.id AND b.blocked_id = $1)
         )
         ORDER BY shared_interest_count DESC,
                  (
                    (p.bio <> '')::int
                    + (p.occupation IS NOT NULL)::int
                    + EXISTS (
                      SELECT 1 FROM profile_social_links s
                      WHERE s.user_id = u.id
                    )::int
                  ) DESC,
                p.updated_at DESC
       LIMIT 50`,
      [viewerId, userIds],
    );
    return result.rows.map(mapProfile);
  }

  async recordRecentlyNearby(
    viewerId: string,
    userIds: string[],
  ): Promise<void> {
    if (userIds.length === 0) return;
    await this.pool.query(
      `INSERT INTO discovery_history (viewer_id, discovered_user_id)
       SELECT $1, candidate_id
       FROM unnest($2::uuid[]) AS candidate_id
       WHERE candidate_id <> $1
       ON CONFLICT DO NOTHING`,
      [viewerId, userIds],
    );
  }

  async listRecentlyNearby(viewerId: string): Promise<RecentProfile[]> {
    const result = await this.pool.query<ProfileRow & { day_label: RecentProfile['dayLabel'] }>(
      `WITH viewer_interests AS (
         SELECT lower(interest_label) AS interest
         FROM profile_interests WHERE user_id = $1
       )
       SELECT p.user_id, p.username, p.full_name, p.occupation,
              ARRAY(
                SELECT i.interest_label FROM profile_interests i
                WHERE i.user_id = p.user_id ORDER BY i.position
              ) AS interests,
              (SELECT count(*)::int
               FROM profile_interests i
               JOIN viewer_interests v
                 ON v.interest = lower(i.interest_label)
               WHERE i.user_id = p.user_id) AS shared_interest_count,
              (u.email_verified_at IS NOT NULL) AS verified,
              CASE CURRENT_DATE - h.discovered_on
                WHEN 0 THEN 'Today'
                WHEN 1 THEN 'Yesterday'
                ELSE CASE
                  WHEN CURRENT_DATE - h.discovered_on < 7 THEN 'This week'
                  ELSE 'Earlier'
                END
              END AS day_label
       FROM discovery_history h
       JOIN app_users u ON u.id = h.discovered_user_id
       JOIN user_profiles p ON p.user_id = u.id
       WHERE h.viewer_id = $1
         AND h.discovered_on >= CURRENT_DATE - 29
         AND u.email_verified_at IS NOT NULL
         AND NOT EXISTS (
           SELECT 1 FROM user_blocks b
           WHERE (b.blocker_id = $1 AND b.blocked_id = u.id)
              OR (b.blocker_id = u.id AND b.blocked_id = $1)
         )
       ORDER BY h.discovered_on DESC, p.username
       LIMIT 100`,
      [viewerId],
    );
    return result.rows.map((row) => ({
      profile: mapProfile(row),
      dayLabel: row.day_label,
    }));
  }

  async clearRecentlyNearby(viewerId: string): Promise<void> {
    await this.pool.query('DELETE FROM discovery_history WHERE viewer_id = $1', [
      viewerId,
    ]);
  }

  async flagAnomaly(
    userId: string,
    reason: 'impossible_speed',
  ): Promise<void> {
    await this.pool.query(
      'INSERT INTO discovery_anomaly_flags (user_id, reason) VALUES ($1, $2)',
      [userId, reason],
    );
  }

  async pruneRecentlyNearby(): Promise<void> {
    await this.pool.query(
      'DELETE FROM discovery_history WHERE discovered_on < CURRENT_DATE - 29',
    );
  }
}
