import { describe, expect, it } from 'vitest';

import { buildApp } from '../src/app.js';
import { AuthService } from '../src/auth/service.js';
import { MemoryAuthMailer, MemoryAuthStore, authConfig } from './auth-fixtures.js';

describe('authentication API routes', () => {
  it('validates input and requires a valid session for verification', async () => {
    const store = new MemoryAuthStore();
    const auth = new AuthService(authConfig, store, new MemoryAuthMailer());
    const app = await buildApp({
      config: authConfig,
      database: { query: async () => ({ rows: [], rowCount: 0 }) },
      redis: { ping: async () => 'PONG' },
      auth,
    });

    try {
      const invalidRegistration = await app.inject({
        method: 'POST',
        url: '/v1/auth/register',
        payload: { email: 'person@example.test', password: 'short' },
      });
      expect(invalidRegistration.statusCode).toBe(400);

      const unauthenticatedVerify = await app.inject({
        method: 'POST',
        url: '/v1/auth/verify-email',
        payload: { code: '123456' },
      });
      expect(unauthenticatedVerify.statusCode).toBe(401);
      expect(unauthenticatedVerify.json()).toEqual({
        error: 'authentication_required',
      });
    } finally {
      await app.close();
    }
  });
});
