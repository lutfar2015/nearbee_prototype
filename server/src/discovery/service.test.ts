import { describe, expect, it, vi } from 'vitest';

import type { AuthPrincipal } from '../auth/store.js';
import { coarsenLocation } from './geohash.js';
import { DiscoveryError, DiscoveryService } from './service.js';
import type {
  Availability,
  DiscoveryDataStore,
  NearbyProfile,
  PresenceDataStore,
} from './store.js';

const principal: AuthPrincipal = {
  id: '00000000-0000-4000-8000-000000000001',
  email: 'nearby@example.test',
  emailVerified: true,
  sessionId: '00000000-0000-4000-8000-000000000002',
};

function makeDataStore() {
  const data: DiscoveryDataStore & {
    availability: Availability;
  } = {
    availability: { mode: 'available', pauseUntil: null } as Availability,
    getAvailability: vi.fn(async () => data.availability),
    setAvailability: vi.fn(async (_userId: string, value: Availability) => {
      data.availability = value;
    }),
    getEligibleProfiles: vi.fn(async (_viewerId: string, ids: string[]) =>
      ids.length
        ? [
            {
              id: '00000000-0000-4000-8000-000000000003',
              username: 'nearby.person',
              name: 'Nearby Person',
              initials: 'NP',
              occupation: 'Designer',
              interests: ['Design', 'Music', 'Art'],
              sharedInterestCount: 2,
              hasActiveStory: false,
              verified: true,
              isFriend: false,
              isFollowing: false,
            } satisfies NearbyProfile,
          ]
        : [],
    ),
    recordRecentlyNearby: vi.fn(async () => {}),
    listRecentlyNearby: vi.fn(async () => []),
    clearRecentlyNearby: vi.fn(async () => {}),
    flagAnomaly: vi.fn(async () => {}),
    pruneRecentlyNearby: vi.fn(async () => {}),
  };
  return data;
}

function makePresenceStore() {
  const presence: PresenceDataStore & {
    candidateIds: string[];
    lastLocation: ReturnType<typeof coarsenLocation> | null;
    allowHeartbeat: boolean;
    updateResult: 'updated' | 'impossible_speed';
  } = {
    candidateIds: ['00000000-0000-4000-8000-000000000003'],
    lastLocation: null as ReturnType<typeof coarsenLocation> | null,
    allowHeartbeat: true,
    updateResult: 'updated' as 'updated' | 'impossible_speed',
    consumeHeartbeat: vi.fn(async () => presence.allowHeartbeat),
    updatePresence: vi.fn(
      async (_userId: string, location: ReturnType<typeof coarsenLocation>) => {
        presence.lastLocation = location;
        return presence.updateResult;
      },
    ),
    searchNearby: vi.fn(async () => presence.candidateIds),
    trackedCandidates: vi.fn(async () => []),
    updateVisibility: vi.fn(async () => true),
    clearPresence: vi.fn(async () => {}),
    sweepExpired: vi.fn(async () => {}),
  };
  return presence;
}

describe('discovery service', () => {
  it('only sends a coarsened cell to ephemeral presence storage', async () => {
    const data = makeDataStore();
    const presence = makePresenceStore();
    const service = new DiscoveryService(data, presence);

    await service.sendPresenceHeartbeat(principal, {
      latitude: 37.7749,
      longitude: -122.4194,
      accuracy: 80,
    });

    expect(presence.updatePresence).toHaveBeenCalledOnce();
    expect(presence.lastLocation).toEqual(
      coarsenLocation(37.7749, -122.4194),
    );
    expect(JSON.stringify(presence.lastLocation)).not.toContain('37.7749');
  });

  it('rejects inaccurate location and unverified users before storing presence', async () => {
    const data = makeDataStore();
    const presence = makePresenceStore();
    const service = new DiscoveryService(data, presence);

    await expect(
      service.sendPresenceHeartbeat(principal, {
        latitude: 37.7749,
        longitude: -122.4194,
        accuracy: 151,
      }),
    ).rejects.toMatchObject({
      code: 'precise_location_required',
    });

    await expect(
      service.sendPresenceHeartbeat(
        { ...principal, emailVerified: false },
        { latitude: 37.7749, longitude: -122.4194, accuracy: 80 },
      ),
    ).rejects.toMatchObject({
      code: 'email_verification_required',
    });
    expect(presence.consumeHeartbeat).not.toHaveBeenCalled();
  });

  it('enforces availability and the per-user heartbeat limit', async () => {
    const data = makeDataStore();
    const presence = makePresenceStore();
    const service = new DiscoveryService(data, presence);
    const input = {
      latitude: 37.7749,
      longitude: -122.4194,
      accuracy: 80,
    };

    data.availability = { mode: 'invisible', pauseUntil: null };
    await expect(
      service.sendPresenceHeartbeat(principal, input),
    ).rejects.toMatchObject({
      code: 'availability_required',
    });
    expect(presence.consumeHeartbeat).not.toHaveBeenCalled();

    data.availability = { mode: 'available', pauseUntil: null };
    presence.allowHeartbeat = false;
    await expect(
      service.sendPresenceHeartbeat(principal, input),
    ).rejects.toMatchObject({
      code: 'presence_rate_limited',
    });
  });

  it('requires a bounded pause expiry and clears presence when pausing', async () => {
    const data = makeDataStore();
    const presence = makePresenceStore();
    const service = new DiscoveryService(data, presence);

    await expect(
      service.setAvailability(
        principal.id,
        'paused',
        new Date(Date.now() + 25 * 60 * 60 * 1000),
      ),
    ).rejects.toMatchObject({ code: 'invalid_pause_until' });
    expect(data.setAvailability).not.toHaveBeenCalled();

    const pauseUntil = new Date(Date.now() + 60 * 60 * 1000);
    await expect(
      service.setAvailability(principal.id, 'paused', pauseUntil),
    ).resolves.toEqual({
      mode: 'paused',
      pauseUntil: pauseUntil.toISOString(),
    });
    expect(presence.clearPresence).toHaveBeenCalledWith(principal.id);
  });

  it('returns only eligible profiles without location fields', async () => {
    const data = makeDataStore();
    const presence = makePresenceStore();
    const service = new DiscoveryService(data, presence, () => 0);

    const profiles = await service.fetchNearby(principal.id);

    expect(profiles).toHaveLength(1);
    expect(profiles[0]?.id).toBe(presence.candidateIds[0]);
    expect(Object.keys(profiles[0] ?? {})).not.toContain('latitude');
    expect(Object.keys(profiles[0] ?? {})).not.toContain('longitude');
    expect(data.recordRecentlyNearby).toHaveBeenCalledWith(
      principal.id,
      [presence.candidateIds[0]],
    );
  });
});
