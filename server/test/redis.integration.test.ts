import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { Redis } from 'ioredis';

import { coarsenLocation } from '../src/discovery/geohash.js';
import { RedisPresenceStore } from '../src/discovery/redis-store.js';

const redisUrl = process.env.TEST_REDIS_URL;
const integration = describe.skipIf(!redisUrl);

integration('Redis ephemeral discovery presence', () => {
  let redis: Redis;
  let store: RedisPresenceStore;
  const userIds = [randomUUID(), randomUUID()];

  beforeAll(async () => {
    redis = new Redis(redisUrl!, { maxRetriesPerRequest: 1 });
    store = new RedisPresenceStore(redis);
    await redis.ping();
  });

  afterAll(async () => {
    if (store) await Promise.all(userIds.map((id) => store.clearPresence(id)));
    if (redis) await redis.quit();
  });

  it('caps heartbeats, stores only coarsened points, and searches active users', async () => {
    const now = Date.now();
    for (let count = 0; count < 6; count += 1) {
      expect(await store.consumeHeartbeat(userIds[0]!, now + count)).toBe(true);
    }
    expect(await store.consumeHeartbeat(userIds[0]!, now + 7)).toBe(false);

    const first = coarsenLocation(37.7749, -122.4194);
    const second = coarsenLocation(37.77491, -122.41939);
    expect(first.geohash).toBe(second.geohash);
    await store.updatePresence(userIds[0]!, first, now);
    await store.updatePresence(userIds[1]!, second, now);
    await expect(store.searchNearby(userIds[0]!, 1_150)).resolves.toContain(
      userIds[1],
    );

    const stored = await redis.hgetall(
      `nearbee:presence:state:${userIds[0]}`,
    );
    expect(stored.geohash).toBe(first.geohash);
    expect(stored.lat).toBe(String(first.latitude));
    expect(stored.lng).toBe(String(first.longitude));
    expect(JSON.stringify(stored)).not.toContain('37.7749');

    expect(
      await store.updatePresence(
        userIds[0]!,
        coarsenLocation(40.7128, -74.006),
        now + 5_000,
      ),
    ).toBe('impossible_speed');
    await expect(
      redis.hget(
        `nearbee:presence:state:${userIds[0]}`,
        'geohash',
      ),
    ).resolves.toBe(first.geohash);
  });

  it('jitter-gates appearance and delays disappearance', async () => {
    const viewer = userIds[0]!;
    const candidate = userIds[1]!;

    await expect(
      store.updateVisibility(viewer, candidate, true, 10_000, 1_000, 1_000),
    ).resolves.toBe(false);
    await expect(
      store.updateVisibility(viewer, candidate, true, 10_999, 1_000, 1_000),
    ).resolves.toBe(false);
    await expect(
      store.updateVisibility(viewer, candidate, true, 11_000, 1_000, 1_000),
    ).resolves.toBe(true);
    await expect(
      store.updateVisibility(viewer, candidate, false, 11_001, 1_000, 1_000),
    ).resolves.toBe(true);
    await expect(
      store.updateVisibility(viewer, candidate, false, 41_000, 1_000, 1_000),
    ).resolves.toBe(false);
  });
});
