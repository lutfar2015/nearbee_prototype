import type { Redis } from 'ioredis';

import type { CoarseLocation } from './geohash.js';
import type { PresenceDataStore } from './store.js';

const presenceKey = 'nearbee:presence:geo';
const expiryKey = 'nearbee:presence:expiry';
const heartbeatScript = `
local now = tonumber(ARGV[1])
local cutoff = now - 60000
redis.call('ZREMRANGEBYSCORE', KEYS[1], '-inf', cutoff)
if redis.call('ZCARD', KEYS[1]) >= 6 then return 0 end
local sequence = redis.call('INCR', KEYS[2])
redis.call('PEXPIRE', KEYS[2], 120000)
redis.call('ZADD', KEYS[1], now, ARGV[2] .. ':' .. now .. ':' .. sequence)
redis.call('PEXPIRE', KEYS[1], 120000)
return 1`;

const updatePresenceScript = `
local previous = redis.call('HMGET', KEYS[3], 'lat', 'lng', 'seen')
if previous[1] then
  local elapsed = math.max(1, tonumber(ARGV[5]) - tonumber(previous[3]))
  local lat1 = math.rad(tonumber(previous[1]))
  local lat2 = math.rad(tonumber(ARGV[2]))
  local dlat = lat2 - lat1
  local dlng = math.rad(tonumber(ARGV[3]) - tonumber(previous[2]))
  local a = math.sin(dlat / 2) * math.sin(dlat / 2)
    + math.cos(lat1) * math.cos(lat2)
    * math.sin(dlng / 2) * math.sin(dlng / 2)
  local distance = 6371000 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
  if distance > math.max(450, elapsed * 0.05556) then return 0 end
end
redis.call('GEOADD', KEYS[1], ARGV[3], ARGV[2], ARGV[1])
redis.call('HSET', KEYS[3],
  'lat', ARGV[2], 'lng', ARGV[3], 'geohash', ARGV[4], 'seen', ARGV[5])
redis.call('SET', KEYS[2], ARGV[5], 'PX', 90000)
redis.call('PEXPIRE', KEYS[3], 90000)
redis.call('ZADD', KEYS[4], tonumber(ARGV[5]) + 90000, ARGV[1])
return 1`;

const sweepScript = `
local expired = redis.call('ZRANGEBYSCORE', KEYS[1], '-inf', ARGV[1], 'LIMIT', 0, 500)
local removed = 0
for _, userId in ipairs(expired) do
  local score = redis.call('ZSCORE', KEYS[1], userId)
  if score and tonumber(score) <= tonumber(ARGV[1]) then
    redis.call('ZREM', KEYS[1], userId)
    redis.call('ZREM', KEYS[2], userId)
    redis.call('DEL', KEYS[3] .. userId, KEYS[4] .. userId)
    removed = removed + 1
  end
end
return removed`;

const clearPresenceScript = `
local candidates = redis.call('SMEMBERS', KEYS[5])
for _, candidateId in ipairs(candidates) do
  redis.call('DEL', ARGV[2] .. ARGV[1] .. ':' .. candidateId)
end
redis.call('DEL', KEYS[5], KEYS[3], KEYS[4])
redis.call('ZREM', KEYS[1], ARGV[1])
redis.call('ZREM', KEYS[2], ARGV[1])
return 1`;

export class RedisPresenceStore implements PresenceDataStore {
  constructor(private readonly redis: Redis) {}

  async consumeHeartbeat(userId: string, now: number): Promise<boolean> {
    const result = await this.redis.eval(
      heartbeatScript,
      2,
      `nearbee:presence:heartbeats:${userId}`,
      `nearbee:presence:heartbeat-sequence:${userId}`,
      now,
      userId,
    );
    return Number(result) === 1;
  }

  async updatePresence(
    userId: string,
    location: CoarseLocation,
    now: number,
  ): Promise<'updated' | 'impossible_speed'> {
    const result = await this.redis.eval(
      updatePresenceScript,
      4,
      presenceKey,
      `nearbee:presence:active:${userId}`,
      `nearbee:presence:state:${userId}`,
      expiryKey,
      userId,
      location.latitude,
      location.longitude,
      location.geohash,
      now,
    );
    return Number(result) === 1 ? 'updated' : 'impossible_speed';
  }

  async searchNearby(
    userId: string,
    radiusMeters: number,
  ): Promise<string[] | null> {
    const state = await this.redis.hmget(
      `nearbee:presence:state:${userId}`,
      'lat',
      'lng',
    );
    if (state[0] === null || state[1] === null) return null;
    const result = await this.redis.call(
      'GEOSEARCH',
      presenceKey,
      'FROMLONLAT',
      state[1],
      state[0],
      'BYRADIUS',
      radiusMeters,
      'm',
      'COUNT',
      100,
      'ANY',
    );
    if (!Array.isArray(result)) return [];
    const userIds = result.filter(
      (candidateId): candidateId is string => typeof candidateId === 'string',
    );
    if (userIds.length === 0) return [];
    const activePipeline = this.redis.pipeline();
    for (const candidateId of userIds) {
      activePipeline.get(`nearbee:presence:active:${candidateId}`);
    }
    const activeChecks = await activePipeline.exec();
    if (!activeChecks) throw new Error('Redis presence lookup failed');
    return userIds.filter((_, index) => {
      const check = activeChecks[index];
      if (!check) throw new Error('Redis presence lookup returned incomplete data');
      const [error, value] = check;
      if (error) throw error;
      return typeof value === 'string';
    });
  }

  async trackedCandidates(viewerId: string): Promise<string[]> {
    return this.redis.smembers(`nearbee:discovery:tracked:${viewerId}`);
  }

  async updateVisibility(
    viewerId: string,
    candidateId: string,
    nearby: boolean,
    now: number,
    appearDelayMs: number,
    disappearDelayMs: number,
  ): Promise<boolean> {
    const trackedKey = `nearbee:discovery:tracked:${viewerId}`;
    const visibilityKey = `nearbee:discovery:visibility:${viewerId}:${candidateId}`;
    const values = await this.redis.hmget(
      visibilityKey,
      'appearsAt',
      'visibleAt',
      'leavesAt',
    );
    let [appearsAt, visibleAt, leavesAt] = values.map((value) =>
      value === null ? null : Number(value),
    );

    if (nearby) {
      if (appearsAt === null) {
        appearsAt = now + appearDelayMs;
        await this.redis.hset(visibilityKey, 'appearsAt', appearsAt);
      }
      if (visibleAt === null && now >= appearsAt) {
        visibleAt = now;
        await this.redis.hset(visibilityKey, 'visibleAt', visibleAt);
      }
      if (leavesAt !== null) {
        leavesAt = null;
        await this.redis.hdel(visibilityKey, 'leavesAt');
      }
      await this.redis.sadd(trackedKey, candidateId);
      const trackedCount = await this.redis.scard(trackedKey);
      if (trackedCount > 200) {
        const excess = await this.redis.spop(trackedKey, trackedCount - 200);
        if (Array.isArray(excess) && excess.length > 0) {
          await this.redis.del(
            ...excess.map(
              (id) => `nearbee:discovery:visibility:${viewerId}:${id}`,
            ),
          );
        }
      }
      await this.redis.pexpire(visibilityKey, 180_000);
      await this.redis.pexpire(trackedKey, 180_000);
      return visibleAt !== null;
    }

    if (visibleAt === null) {
      await this.redis.srem(trackedKey, candidateId);
      await this.redis.del(visibilityKey);
      return false;
    }
    if (leavesAt === null) {
      leavesAt = Math.max(visibleAt + 30_000, now + disappearDelayMs);
      await this.redis.hset(visibilityKey, 'leavesAt', leavesAt);
    }
    await this.redis.pexpire(visibilityKey, 180_000);
    await this.redis.pexpire(trackedKey, 180_000);
    if (now >= leavesAt) {
      await this.redis.srem(trackedKey, candidateId);
      await this.redis.del(visibilityKey);
      return false;
    }
    return true;
  }

  async clearPresence(userId: string): Promise<void> {
    await this.redis.eval(
      clearPresenceScript,
      5,
      presenceKey,
      expiryKey,
      `nearbee:presence:active:${userId}`,
      `nearbee:presence:state:${userId}`,
      `nearbee:discovery:tracked:${userId}`,
      userId,
      'nearbee:discovery:visibility:',
    );
  }

  async sweepExpired(now: number): Promise<void> {
    await this.redis.eval(
      sweepScript,
      4,
      expiryKey,
      presenceKey,
      'nearbee:presence:active:',
      'nearbee:presence:state:',
      now,
    );
  }

}
