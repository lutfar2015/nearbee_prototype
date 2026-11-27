import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';

import type { AuthService } from '../auth/service.js';
import type { AuthPrincipal } from '../auth/store.js';
import { ProfileError, ProfileService } from './service.js';

const profileInputSchema = z.object({
  username: z.string().min(3).max(30),
  fullName: z.string().min(2).max(50),
  dateOfBirth: z.string(),
  gender: z.string().max(40).optional(),
  showGender: z.boolean().default(false),
  occupation: z.string().max(40).optional(),
  bio: z.string().max(150).default(''),
  interests: z.array(z.string().max(40)).min(3).max(10),
  socialLinks: z
    .object({
      instagram: z.string().max(30).optional(),
      tiktok: z.string().max(30).optional(),
      facebook: z.string().max(30).optional(),
      x: z.string().max(30).optional(),
    })
    .default({}),
});

export async function registerProfileRoutes(
  app: FastifyInstance,
  auth: AuthService,
  profiles: ProfileService,
): Promise<void> {
  app.get(
    '/v1/me/profile',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      const profile = await profiles.getMyProfile(request.authPrincipal!.id);
      return profile ? reply.send(profile) : reply.code(404).send({ error: 'profile_not_found' });
    },
  );

  app.put(
    '/v1/me/profile',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      const body = profileInputSchema.safeParse(request.body);
      if (!body.success || !request.authPrincipal) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        return reply.send(
          await profiles.saveOnboardingProfile(request.authPrincipal, body.data),
        );
      } catch (error) {
        return sendProfileError(error, reply, request);
      }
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
      } else {
        request.log.error(
          { errorName: error instanceof Error ? error.name : 'UnknownError' },
          'Profile authentication failed',
        );
        await reply.code(500).send({ error: 'internal_error' });
      }
    }
  };
}

function sendProfileError(
  error: unknown,
  reply: FastifyReply,
  request: FastifyRequest,
) {
  if (error instanceof ProfileError) {
    if (error.statusCode >= 500) {
      request.log.error({ code: error.code }, 'Profile service failed');
      return reply.code(500).send({ error: 'internal_error' });
    }
    return reply.code(error.statusCode).send({ error: error.code });
  }
  request.log.error(
    { errorName: error instanceof Error ? error.name : 'UnknownError' },
    'Profile update failed',
  );
  return reply.code(500).send({ error: 'internal_error' });
}
