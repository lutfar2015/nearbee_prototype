import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';

import { AuthError, AuthService } from './service.js';
import type { AuthPrincipal } from './store.js';

declare module 'fastify' {
  interface FastifyRequest {
    authPrincipal: AuthPrincipal | null;
  }
}

const emailSchema = z.string().trim().email().max(254);
const passwordSchema = z.string().min(10).max(128);
const registerSchema = z.object({
  email: emailSchema,
  password: passwordSchema,
});
const loginSchema = z.object({
  email: emailSchema,
  password: z.string().min(1).max(128),
});
const verificationSchema = z.object({
  code: z.string().regex(/^\d{6}$/),
});
const refreshSchema = z.object({
  refreshToken: z.string().min(40).max(128),
});
const resendSchema = z.object({ email: emailSchema });

export async function registerAuthRoutes(
  app: FastifyInstance,
  auth: AuthService,
): Promise<void> {
  app.decorateRequest('authPrincipal', null);

  app.post(
    '/v1/auth/register',
    { config: { rateLimit: { max: 3, timeWindow: '15 minutes' } } },
    async (request, reply) => {
      const body = registerSchema.safeParse(request.body);
      if (!body.success) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        return reply.code(201).send(
          await auth.register(body.data.email, body.data.password),
        );
      } catch (error) {
        return sendAuthError(error, reply, request);
      }
    },
  );

  app.post(
    '/v1/auth/login',
    { config: { rateLimit: { max: 5, timeWindow: '15 minutes' } } },
    async (request, reply) => {
      const body = loginSchema.safeParse(request.body);
      if (!body.success) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        return reply.send(
          await auth.login(body.data.email, body.data.password),
        );
      } catch (error) {
        return sendAuthError(error, reply, request);
      }
    },
  );

  app.post(
    '/v1/auth/verify-email',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      const body = verificationSchema.safeParse(request.body);
      if (!body.success || !request.authPrincipal) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        const accessToken = await auth.verifyEmail(
          request.authPrincipal.id,
          request.authPrincipal.sessionId,
          request.authPrincipal.email,
          body.data.code,
        );
        return reply.send({ accessToken, emailVerified: true });
      } catch (error) {
        return sendAuthError(error, reply, request);
      }
    },
  );

  app.post(
    '/v1/auth/resend-verification',
    { config: { rateLimit: { max: 3, timeWindow: '15 minutes' } } },
    async (request, reply) => {
      const body = resendSchema.safeParse(request.body);
      if (!body.success) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        await auth.resendVerification(body.data.email);
        return reply.code(202).send({ status: 'accepted' });
      } catch (error) {
        return sendAuthError(error, reply, request);
      }
    },
  );

  app.post(
    '/v1/auth/refresh',
    { config: { rateLimit: { max: 20, timeWindow: '15 minutes' } } },
    async (request, reply) => {
      const body = refreshSchema.safeParse(request.body);
      if (!body.success) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        return reply.send(await auth.refresh(body.data.refreshToken));
      } catch (error) {
        return sendAuthError(error, reply, request);
      }
    },
  );

  app.post(
    '/v1/auth/logout',
    { preHandler: authenticate(auth) },
    async (request, reply) => {
      const body = refreshSchema.safeParse(request.body);
      if (!body.success || !request.authPrincipal) {
        return reply.code(400).send({ error: 'invalid_request' });
      }
      try {
        await auth.logout(
          request.authPrincipal.id,
          request.authPrincipal.sessionId,
          body.data.refreshToken,
        );
        return reply.code(204).send();
      } catch (error) {
        return sendAuthError(error, reply, request);
      }
    },
  );
}

function authenticate(auth: AuthService) {
  return async (request: FastifyRequest, reply: FastifyReply): Promise<void> => {
    const authorization = request.headers.authorization;
    const token = authorization?.match(/^Bearer ([A-Za-z0-9._-]+)$/)?.[1];
    if (!token) {
      await reply.code(401).send({ error: 'authentication_required' });
      return;
    }

    try {
      request.authPrincipal = await auth.authenticate(token);
    } catch (error) {
      await sendAuthError(error, reply, request);
    }
  };
}

function sendAuthError(
  error: unknown,
  reply: FastifyReply,
  request: FastifyRequest,
) {
  if (error instanceof AuthError) {
    if (error.code === 'email_delivery_unavailable') {
      return reply.code(503).send({ error: error.code });
    }
    if (error.statusCode >= 500) {
      request.log.error({ code: error.code }, 'Authentication service failed');
      return reply.code(500).send({ error: 'internal_error' });
    }
    return reply.code(error.statusCode).send({ error: error.code });
  }

  request.log.error(
    { errorName: error instanceof Error ? error.name : 'UnknownError' },
    'Authentication request failed',
  );
  return reply.code(500).send({ error: 'internal_error' });
}
