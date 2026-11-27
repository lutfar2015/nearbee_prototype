import 'dotenv/config';

import { Redis } from 'ioredis';
import { Pool } from 'pg';

import { buildApp } from './app.js';
import { SmtpAuthMailer } from './auth/mailer.js';
import { PostgresAuthStore } from './auth/store.js';
import { AuthService } from './auth/service.js';
import { loadConfig } from './config.js';
import { ProfileService } from './profile/service.js';
import { DiscoveryService } from './discovery/service.js';
import { PostgresDiscoveryStore } from './discovery/store.js';
import { RedisPresenceStore } from './discovery/redis-store.js';

const config = loadConfig();
const database = new Pool({
  connectionString: config.DATABASE_URL,
  max: 20,
  idleTimeoutMillis: 30_000,
  connectionTimeoutMillis: 5_000,
});
const redis = new Redis(config.REDIS_URL, {
  lazyConnect: true,
  maxRetriesPerRequest: 2,
  enableOfflineQueue: false,
  connectTimeout: 5_000,
});

const auth = new AuthService(
  config,
  new PostgresAuthStore(database),
  new SmtpAuthMailer(config),
);
const discovery = new DiscoveryService(
  new PostgresDiscoveryStore(database),
  new RedisPresenceStore(redis),
);
const app = await buildApp({
  config,
  database,
  redis,
  auth,
  profiles: new ProfileService(database),
  discovery,
  rateLimitRedis: redis,
});
let closing = false;
let presenceSweep: NodeJS.Timeout | undefined;
let historyPrune: NodeJS.Timeout | undefined;

async function shutdown(signal: string): Promise<void> {
  if (closing) return;
  closing = true;
  app.log.info({ signal }, 'Shutting down');

  try {
    await app.close();
    if (presenceSweep) clearInterval(presenceSweep);
    if (historyPrune) clearInterval(historyPrune);
    await Promise.all([database.end(), redis.quit()]);
    process.exitCode = 0;
  } catch (error) {
    app.log.error({ err: error }, 'Graceful shutdown failed');
    process.exitCode = 1;
  }
}

process.once('SIGINT', () => void shutdown('SIGINT'));
process.once('SIGTERM', () => void shutdown('SIGTERM'));

try {
  await redis.connect();
  await discovery.sweepExpiredPresence();
  await discovery.pruneRecentlyNearby();
  presenceSweep = setInterval(() => {
    void discovery.sweepExpiredPresence().catch((error: unknown) => {
      app.log.error(
        { errorName: error instanceof Error ? error.name : 'UnknownError' },
        'Presence expiry sweep failed',
      );
    });
  }, 15_000);
  historyPrune = setInterval(() => {
    void discovery.pruneRecentlyNearby().catch((error: unknown) => {
      app.log.error(
        { errorName: error instanceof Error ? error.name : 'UnknownError' },
        'Discovery history cleanup failed',
      );
    });
  }, 24 * 60 * 60 * 1000);
  presenceSweep.unref();
  historyPrune.unref();
  await app.listen({ host: config.HOST, port: config.PORT });
} catch (error) {
  app.log.fatal({ err: error }, 'Server startup failed');
  await Promise.allSettled([database.end(), redis.quit()]);
  process.exitCode = 1;
}
