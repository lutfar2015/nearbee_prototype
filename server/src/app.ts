import Fastify, { type FastifyError, type FastifyInstance } from 'fastify';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import type { Pool } from 'pg';
import type { Redis } from 'ioredis';

import type { AppConfig } from './config.js';
import type { AuthService } from './auth/service.js';
import { registerAuthRoutes } from './auth/routes.js';
import type { ProfileService } from './profile/service.js';
import { registerProfileRoutes } from './profile/routes.js';
import type { DiscoveryService } from './discovery/service.js';
import { registerDiscoveryRoutes } from './discovery/routes.js';

export interface Dependencies {
  config: AppConfig;
  database: Pick<Pool, 'query'>;
  redis: Pick<Redis, 'ping'>;
  auth?: AuthService;
  profiles?: ProfileService;
  discovery?: DiscoveryService;
  rateLimitRedis?: Redis;
}

export async function buildApp({
  config,
  database,
  redis,
  auth,
  profiles,
  discovery,
  rateLimitRedis,
}: Dependencies): Promise<FastifyInstance> {
  const app = Fastify({
    logger: {
      level: config.LOG_LEVEL,
      redact: {
        paths: [
          'req.headers.authorization',
          'req.headers.cookie',
          'req.body.email',
          'req.body.password',
          'req.body.token',
          'req.body.refreshToken',
          'req.body.code',
          'req.body.otp',
          'req.body.lat',
          'req.body.lng',
          'req.body.latitude',
          'req.body.longitude',
          'req.body.accuracy',
        ],
        censor: '[REDACTED]',
      },
    },
    trustProxy: config.TRUST_PROXY,
    requestIdHeader: 'x-request-id',
  });

  await app.register(helmet, {
    global: true,
    contentSecurityPolicy: false,
  });
  await app.register(rateLimit, {
    global: true,
    max: 120,
    timeWindow: '1 minute',
    keyGenerator: (request) => request.ip,
    ...(rateLimitRedis ? { redis: rateLimitRedis } : {}),
  });

  app.get('/health/live', async () => ({ status: 'ok' }));
  if (auth) await registerAuthRoutes(app, auth);
  if (auth && profiles) await registerProfileRoutes(app, auth, profiles);
  if (auth && discovery) await registerDiscoveryRoutes(app, auth, discovery);

  app.get('/health/ready', async (_request, reply) => {
    try {
      await Promise.all([database.query('SELECT 1'), redis.ping()]);
      return { status: 'ready' };
    } catch (error) {
      app.log.error({ err: error }, 'Readiness check failed');
      return reply.code(503).send({ status: 'not_ready' });
    }
  });

  app.setErrorHandler((error: FastifyError, request, reply) => {
    if (error.validation) {
      return reply.code(400).send({
        error: 'invalid_request',
        requestId: request.id,
      });
    }

    if (error.statusCode === 429) {
      return reply.code(429).send({
        error: 'rate_limited',
        requestId: request.id,
      });
    }

    request.log.error({ err: error }, 'Unhandled request error');
    return reply.code(500).send({
      error: 'internal_error',
      requestId: request.id,
    });
  });

  return app;
}
