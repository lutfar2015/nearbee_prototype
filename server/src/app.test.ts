import { afterEach, describe, expect, it, vi } from 'vitest';

import { buildApp } from './app.js';
import type { AppConfig } from './config.js';

const config: AppConfig = {
  NODE_ENV: 'test',
  HOST: '127.0.0.1',
  PORT: 8080,
  TRUST_PROXY: false,
  DATABASE_URL: 'postgres://localhost/nearbee',
  REDIS_URL: 'redis://localhost:6379',
  JWT_SECRET: 'test-secret-with-more-than-thirty-two-characters',
  OTP_PEPPER: 'test-pepper-with-more-than-thirty-two-characters',
  SMTP_URL: 'smtp://localhost:1025',
  MAIL_FROM: 'no-reply@example.test',
  LOG_LEVEL: 'silent',
};

describe('health endpoints', () => {
  let app: Awaited<ReturnType<typeof buildApp>> | undefined;

  afterEach(async () => {
    await app?.close();
    app = undefined;
  });

  it('reports liveness without exposing dependency details', async () => {
    app = await buildApp({
      config,
      database: { query: vi.fn() },
      redis: { ping: vi.fn() },
    });

    const response = await app.inject('/health/live');

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ status: 'ok' });
  });

  it('reports readiness only when PostgreSQL and Redis are available', async () => {
    const query = vi.fn().mockResolvedValue({ rows: [{ '?column?': 1 }] });
    const ping = vi.fn().mockResolvedValue('PONG');
    app = await buildApp({
      config,
      database: { query },
      redis: { ping },
    });

    const response = await app.inject('/health/ready');

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ status: 'ready' });
    expect(query).toHaveBeenCalledWith('SELECT 1');
    expect(ping).toHaveBeenCalledOnce();
  });

  it('fails readiness closed when either dependency is unavailable', async () => {
    app = await buildApp({
      config,
      database: { query: vi.fn().mockRejectedValue(new Error('database down')) },
      redis: { ping: vi.fn().mockResolvedValue('PONG') },
    });

    const response = await app.inject('/health/ready');

    expect(response.statusCode).toBe(503);
    expect(response.json()).toEqual({ status: 'not_ready' });
    expect(response.body).not.toContain('database down');
  });
});
