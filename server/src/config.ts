import { isIP } from 'node:net';

import { z } from 'zod';

function validTrustedProxy(value: string): boolean {
  const [address, prefix, ...extra] = value.split('/');
  if (!address || extra.length > 0) return false;
  const version = isIP(address);
  if (version === 0) return false;
  if (prefix === undefined) return true;
  if (!/^\d+$/.test(prefix)) return false;
  const bits = Number(prefix);
  return bits >= 0 && bits <= (version === 4 ? 32 : 128);
}

function protocolOf(value: string): string {
  try {
    return new URL(value).protocol;
  } catch {
    return '';
  }
}

function usesVerifiedDatabaseTls(value: string): boolean {
  try {
    return new URL(value).searchParams.get('sslmode') === 'verify-full';
  } catch {
    return false;
  }
}

const configSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  HOST: z.string().min(1).default('0.0.0.0'),
  PORT: z.coerce.number().int().min(1).max(65535).default(8080),
  TRUST_PROXY: z
    .string()
    .default('')
    .transform((value) =>
      value.trim() ? value.split(',').map((proxy) => proxy.trim()) : false,
    )
    .refine(
      (value) =>
        value === false ||
        (value.length > 0 && value.every(validTrustedProxy)),
      'must be a comma-separated list of trusted proxy addresses',
    ),
  DATABASE_URL: z
    .string()
    .url()
    .refine((value) =>
      ['postgres:', 'postgresql:'].includes(protocolOf(value)),
    ),
  REDIS_URL: z
    .string()
    .url()
    .refine((value) => ['redis:', 'rediss:'].includes(protocolOf(value))),
  JWT_SECRET: z.string().min(32),
  OTP_PEPPER: z.string().min(32),
  SMTP_URL: z
    .string()
    .url()
    .refine((value) => ['smtp:', 'smtps:'].includes(protocolOf(value))),
  MAIL_FROM: z.string().email(),
  LOG_LEVEL: z
    .enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent'])
    .default('info'),
}).superRefine((config, context) => {
  if (config.JWT_SECRET === config.OTP_PEPPER) {
    context.addIssue({
      code: 'custom',
      path: ['OTP_PEPPER'],
      message: 'must be different from JWT_SECRET',
    });
  }
  if (config.NODE_ENV === 'production') {
    if (protocolOf(config.SMTP_URL) !== 'smtps:') {
      context.addIssue({
        code: 'custom',
        path: ['SMTP_URL'],
        message: 'must use SMTPS in production',
      });
    }
    if (protocolOf(config.REDIS_URL) !== 'rediss:') {
      context.addIssue({
        code: 'custom',
        path: ['REDIS_URL'],
        message: 'must use TLS for Redis in production',
      });
    }
    if (!usesVerifiedDatabaseTls(config.DATABASE_URL)) {
      context.addIssue({
        code: 'custom',
        path: ['DATABASE_URL'],
        message: 'must use sslmode=verify-full in production',
      });
    }
  }
});

export type AppConfig = z.infer<typeof configSchema>;

export function loadConfig(source: NodeJS.ProcessEnv = process.env): AppConfig {
  const parsed = configSchema.safeParse(source);
  if (!parsed.success) {
    const details = parsed.error.issues
      .map((issue) => `${issue.path.join('.')}: ${issue.message}`)
      .join('; ');
    throw new Error(`Invalid server configuration: ${details}`);
  }
  return parsed.data;
}

export function loadDatabaseUrl(source: NodeJS.ProcessEnv = process.env): string {
  const parsed = configSchema.shape.DATABASE_URL.safeParse(source.DATABASE_URL);
  if (!parsed.success) {
    throw new Error('Invalid server configuration: DATABASE_URL must be a URL');
  }
  return parsed.data;
}
