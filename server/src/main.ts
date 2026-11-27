import 'dotenv/config';

import { Redis } from 'ioredis';
import { Pool } from 'pg';

import { buildApp } from './app.js';
import { SmtpAuthMailer } from './auth/mailer.js';
import { PostgresAuthStore } from './auth/store.js';
import { AuthService } from './auth/service.js';
import { loadConfig } from './config.js';
import { ProfileService } from './profile/service.js';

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
const app = await buildApp({
  config,
  database,
  redis,
  auth,
  profiles: new ProfileService(database),
  rateLimitRedis: redis,
});
let closing = false;

async function shutdown(signal: string): Promise<void> {
  if (closing) return;
  closing = true;
  app.log.info({ signal }, 'Shutting down');

  try {
    await app.close();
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
  await app.listen({ host: config.HOST, port: config.PORT });
} catch (error) {
  app.log.fatal({ err: error }, 'Server startup failed');
  await Promise.allSettled([database.end(), redis.quit()]);
  process.exitCode = 1;
}
