import { describe, expect, it } from 'vitest';

import { loadConfig } from './config.js';

describe('loadConfig', () => {
  it('requires explicit database and Redis connection URLs', () => {
    expect(() => loadConfig({})).toThrow('Invalid server configuration');
  });

  it('applies safe local defaults while requiring infrastructure URLs', () => {
    expect(
      loadConfig({
        DATABASE_URL: 'postgres://localhost/nearbee',
        REDIS_URL: 'redis://localhost:6379',
        JWT_SECRET: 'test-secret-with-more-than-thirty-two-characters',
        OTP_PEPPER: 'test-pepper-with-more-than-thirty-two-characters',
        SMTP_URL: 'smtp://localhost:1025',
        MAIL_FROM: 'no-reply@example.test',
      }),
    ).toMatchObject({
      NODE_ENV: 'development',
      HOST: '0.0.0.0',
      PORT: 8080,
      TRUST_PROXY: false,
      LOG_LEVEL: 'info',
    });
  });

  it('rejects invalid ports and URLs', () => {
    expect(() =>
      loadConfig({
        PORT: '70000',
        DATABASE_URL: 'not-a-url',
        REDIS_URL: 'redis://localhost:6379',
        JWT_SECRET: 'short',
        OTP_PEPPER: 'short',
        SMTP_URL: 'http://localhost:1025',
        MAIL_FROM: 'invalid',
      }),
    ).toThrow('Invalid server configuration');
  });

  it('rejects shared cryptographic secrets and untrusted proxy wildcards', () => {
    expect(() =>
      loadConfig({
        DATABASE_URL: 'postgres://localhost/nearbee',
        REDIS_URL: 'redis://localhost:6379',
        JWT_SECRET: 'same-test-secret-with-more-than-thirty-two-characters',
        OTP_PEPPER: 'same-test-secret-with-more-than-thirty-two-characters',
        SMTP_URL: 'smtp://localhost:1025',
        MAIL_FROM: 'no-reply@example.test',
        TRUST_PROXY: '*',
      }),
    ).toThrow('Invalid server configuration');
  });

  it('requires TLS-protected infrastructure in production', () => {
    expect(() =>
      loadConfig({
        NODE_ENV: 'production',
        DATABASE_URL: 'postgres://localhost/nearbee',
        REDIS_URL: 'redis://localhost:6379',
        JWT_SECRET: 'production-jwt-secret-with-more-than-32-characters',
        OTP_PEPPER: 'production-otp-pepper-with-more-than-32-characters',
        SMTP_URL: 'smtp://localhost:1025',
        MAIL_FROM: 'no-reply@example.test',
      }),
    ).toThrow('Invalid server configuration');
  });
});
