import { randomUUID } from 'node:crypto';
import { describe, expect, it, vi } from 'vitest';

import { buildApp } from '../src/app.js';
import { AuthService } from '../src/auth/service.js';
import { DiscoveryService } from '../src/discovery/service.js';
import type {
  Availability,
  DiscoveryDataStore,
  PresenceDataStore,
} from '../src/discovery/store.js';
import { MemoryAuthMailer, MemoryAuthStore, authConfig } from './auth-fixtures.js';

describe('discovery API routes', () => {
  it('authenticates discovery requests and never echoes submitted coordinates', async () => {
    const store = new MemoryAuthStore();
    store.account = {
      id: randomUUID(),
      email: 'discovery@example.test',
      passwordHash: 'unused',
      emailVerified: false,
    };
    const auth = new AuthService(authConfig, store, new MemoryAuthMailer());
    const tokens = await auth.issueTokens(store.account);
    const data: DiscoveryDataStore & { availability: Availability } = {
      availability: { mode: 'invisible', pauseUntil: null },
      getAvailability: vi.fn(async () => data.availability),
      setAvailability: vi.fn(async (_userId, availability) => {
        data.availability = availability;
      }),
      getEligibleProfiles: vi.fn(async () => []),
      recordRecentlyNearby: vi.fn(async () => {}),
      listRecentlyNearby: vi.fn(async () => []),
      clearRecentlyNearby: vi.fn(async () => {}),
      flagAnomaly: vi.fn(async () => {}),
      pruneRecentlyNearby: vi.fn(async () => {}),
    };
    const presence: PresenceDataStore = {
      consumeHeartbeat: vi.fn(async () => true),
      updatePresence: vi.fn(async () => 'updated'),
      searchNearby: vi.fn(async () => []),
      trackedCandidates: vi.fn(async () => []),
      updateVisibility: vi.fn(async () => false),
      clearPresence: vi.fn(async () => {}),
      sweepExpired: vi.fn(async () => {}),
    };
    const app = await buildApp({
      config: authConfig,
      database: { query: vi.fn(async () => ({ rows: [] })) },
      redis: { ping: vi.fn(async () => 'PONG') },
      auth,
      discovery: new DiscoveryService(data, presence),
    });

    try {
      const unauthorized = await app.inject({
        method: 'POST',
        url: '/v1/presence',
        payload: { lat: 37.7749, lng: -122.4194, accuracy: 80 },
      });
      expect(unauthorized.statusCode).toBe(401);

      const availability = await app.inject({
        method: 'GET',
        url: '/v1/me/availability',
        headers: { authorization: `Bearer ${tokens.accessToken}` },
      });
      expect(availability.statusCode).toBe(200);
      expect(availability.json()).toEqual({
        mode: 'invisible',
        pauseUntil: null,
      });

      const heartbeat = await app.inject({
        method: 'POST',
        url: '/v1/presence',
        headers: { authorization: `Bearer ${tokens.accessToken}` },
        payload: { lat: 37.7749, lng: -122.4194, accuracy: 80 },
      });
      expect(heartbeat.statusCode).toBe(403);
      expect(heartbeat.json()).toEqual({ error: 'email_verification_required' });
      expect(heartbeat.body).not.toContain('37.7749');
      expect(presence.consumeHeartbeat).not.toHaveBeenCalled();
    } finally {
      await app.close();
    }
  });
});
