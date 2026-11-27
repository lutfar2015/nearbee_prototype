import { randomInt } from 'node:crypto';

import type { AuthPrincipal } from '../auth/store.js';
import { coarsenLocation, isValidCoordinate } from './geohash.js';
import type {
  Availability,
  AvailabilityMode,
  DiscoveryDataStore,
  NearbyProfile,
  PresenceDataStore,
  RecentProfile,
} from './store.js';

export class DiscoveryError extends Error {
  constructor(
    readonly statusCode: number,
    readonly code: string,
  ) {
    super(code);
  }
}

export interface PresenceInput {
  latitude: number;
  longitude: number;
  accuracy: number;
}

export class DiscoveryService {
  constructor(
    private readonly data: DiscoveryDataStore,
    private readonly presence: PresenceDataStore,
    private readonly randomDelay: () => number = () =>
      randomInt(20_000, 60_001),
  ) {}

  getAvailability(userId: string): Promise<Availability> {
    return this.data.getAvailability(userId);
  }

  async setAvailability(
    userId: string,
    mode: AvailabilityMode,
    pauseUntil: Date | null,
  ): Promise<Availability> {
    const now = Date.now();
    if (mode === 'paused') {
      if (
        !pauseUntil ||
        pauseUntil.getTime() <= now ||
        pauseUntil.getTime() > now + 24 * 60 * 60 * 1000
      ) {
        throw new DiscoveryError(400, 'invalid_pause_until');
      }
    } else if (pauseUntil) {
      throw new DiscoveryError(400, 'invalid_pause_until');
    }

    const availability = {
      mode,
      pauseUntil: pauseUntil?.toISOString() ?? null,
    };
    await this.data.setAvailability(userId, availability);
    if (mode !== 'available') await this.presence.clearPresence(userId);
    return availability;
  }

  async sendPresenceHeartbeat(
    principal: AuthPrincipal,
    input: PresenceInput,
  ): Promise<void> {
    if (!principal.emailVerified) {
      throw new DiscoveryError(403, 'email_verification_required');
    }
    if (!isValidCoordinate(input.latitude, input.longitude)) {
      throw new DiscoveryError(400, 'invalid_location');
    }
    if (!Number.isFinite(input.accuracy) || input.accuracy < 0 || input.accuracy > 150) {
      throw new DiscoveryError(422, 'precise_location_required');
    }
    if ((await this.data.getAvailability(principal.id)).mode !== 'available') {
      throw new DiscoveryError(409, 'availability_required');
    }

    const now = Date.now();
    if (!(await this.presence.consumeHeartbeat(principal.id, now))) {
      throw new DiscoveryError(429, 'presence_rate_limited');
    }
    const result = await this.presence.updatePresence(
      principal.id,
      coarsenLocation(input.latitude, input.longitude),
      now,
    );
    if (result === 'impossible_speed') {
      await this.data.flagAnomaly(principal.id, 'impossible_speed');
      throw new DiscoveryError(422, 'presence_update_rejected');
    }
    if ((await this.data.getAvailability(principal.id)).mode !== 'available') {
      await this.presence.clearPresence(principal.id);
      throw new DiscoveryError(409, 'availability_required');
    }
  }

  async fetchNearby(userId: string): Promise<NearbyProfile[]> {
    if ((await this.data.getAvailability(userId)).mode !== 'available') return [];
    const currentLocationIds = await this.presence.searchNearby(userId, 1_000);
    if (currentLocationIds === null) return [];
    const ownPresence = await this.presence.trackedCandidates(userId);
    const nearbyIds = new Set(currentLocationIds);
    const trackedIds = new Set([...ownPresence, ...currentLocationIds]);
    const visibility = new Map<string, boolean>();

    for (const candidateId of trackedIds) {
      if (candidateId === userId) continue;
      visibility.set(
        candidateId,
        await this.presence.updateVisibility(
          userId,
          candidateId,
          nearbyIds.has(candidateId),
          Date.now(),
          this.randomDelay(),
          this.randomDelay(),
        ),
      );
    }

    const visibleIds = [...visibility]
      .filter(([, visible]) => visible)
      .map(([candidateId]) => candidateId);
    const profiles = await this.data.getEligibleProfiles(userId, visibleIds);
    await this.data.recordRecentlyNearby(
      userId,
      profiles.map((profile) => profile.id),
    );
    return profiles;
  }

  async fetchRecent(userId: string): Promise<RecentProfile[]> {
    return this.data.listRecentlyNearby(userId);
  }

  clearRecent(userId: string): Promise<void> {
    return this.data.clearRecentlyNearby(userId);
  }

  async sweepExpiredPresence(now = Date.now()): Promise<void> {
    await this.presence.sweepExpired(now);
  }

  pruneRecentlyNearby(): Promise<void> {
    return this.data.pruneRecentlyNearby();
  }

}
