import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';

import type { AuthService } from '../auth/service.js';
import { DiscoveryError, DiscoveryService } from './service.js';
import type { AvailabilityMode } from './store.js';

const presenceSchema = z
  .object({
    lat: z.number().finite().min(-90).max(90),
    lng: z.number().finite().min(-180).max(180),
    accuracy: z.number().finite().min(0).max(150),
  })
  .strict();

const availabilitySchema = z
  .object({
    mode: z.enum(['available', 'invisible', 'paused']),
    pauseUntil: z.string().datetime({ offset: true }).optional(),
  })
  .strict();

export async function registerDiscoveryRoutes(
  app: FastifyInstance,
  auth: AuthService,
  discovery: DiscoveryService,
): Promise<void> {
  app.get(
    '/v1/me/availability',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      if (!request.authPrincipal) {
        return reply.code(401).send({ error: 'authentication_required' });
      }
      return reply.send(
        await discovery.getAvailability(request.authPrincipal.id),
      );
    },
  );

  app.put(
    '/v1/me/availability',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      const body = availabilitySchema.safeParse(request.body);
      if (!body.success || !request.authPrincipal) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      const mode: AvailabilityMode = body.data.mode;
      const pauseUntil = body.data.pauseUntil
        ? new Date(body.data.pauseUntil)
        : null;
      try {
        return reply.send(
          await discovery.setAvailability(
            request.authPrincipal.id,
            mode,
            pauseUntil,
          ),
        );
      } catch (error) {
        return sendDiscoveryError(error, reply, request);
      }
    },
  );

  app.post(
    '/v1/presence',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      const body = presenceSchema.safeParse(request.body);
      if (!body.success || !request.authPrincipal) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        await discovery.sendPresenceHeartbeat(request.authPrincipal, {
          latitude: body.data.lat,
          longitude: body.data.lng,
          accuracy: body.data.accuracy,
        });
        return reply.code(204).send();
      } catch (error) {
        return sendDiscoveryError(error, reply, request);
      }
    },
  );

  app.get(
    '/v1/discovery/nearby',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      if (!request.authPrincipal) {
        return reply.code(401).send({ error: 'authentication_required' });
      }
      try {
        return reply.send({
          profiles: await discovery.fetchNearby(request.authPrincipal.id),
        });
      } catch (error) {
        return sendDiscoveryError(error, reply, request);
      }
    },
  );

  app.get(
    '/v1/discovery/recent',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      if (!request.authPrincipal) {
        return reply.code(401).send({ error: 'authentication_required' });
      }
      return reply.send({
        profiles: await discovery.fetchRecent(request.authPrincipal.id),
      });
    },
  );

  app.delete(
    '/v1/discovery/recent',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      if (!request.authPrincipal) {
        return reply.code(401).send({ error: 'authentication_required' });
      }
      await discovery.clearRecent(request.authPrincipal.id);
      return reply.code(204).send();
    },
  );
}

function authenticate(auth: AuthService) {
  return async (request: FastifyRequest, reply: FastifyReply): Promise<void> => {
    const token = request.headers.authorization?.match(
      /^Bearer ([A-Za-z0-9._-]+)$/,
    )?.[1];
    if (!token) {
      await reply.code(401).send({ error: 'authentication_required' });
      return;
    }
    try {
      request.authPrincipal = await auth.authenticate(token);
    } catch (error) {
      if (error instanceof Error && 'statusCode' in error) {
        await reply.code(401).send({ error: 'invalid_access_token' });
        return;
      }
      request.log.error(
        { errorName: error instanceof Error ? error.name : 'UnknownError' },
        'Discovery authentication failed',
      );
      await reply.code(500).send({ error: 'internal_error' });
    }
  };
}

function sendDiscoveryError(
  error: unknown,
  reply: FastifyReply,
  request: FastifyRequest,
) {
  if (error instanceof DiscoveryError) {
    return reply.code(error.statusCode).send({ error: error.code });
  }
  request.log.error(
    { errorName: error instanceof Error ? error.name : 'UnknownError' },
    'Discovery request failed',
  );
  return reply.code(500).send({ error: 'internal_error' });
}
