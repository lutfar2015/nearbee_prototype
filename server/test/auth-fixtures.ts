import { randomUUID, timingSafeEqual } from 'node:crypto';

import type { AppConfig } from '../src/config.js';
import type { AuthMailer } from '../src/auth/mailer.js';
import type {
  AuthAccount,
  AuthPrincipal,
  AuthStore,
} from '../src/auth/store.js';

export const authConfig: AppConfig = {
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

export class MemoryAuthStore implements AuthStore {
  account: AuthAccount | null = null;
  verification: { hash: Buffer; expiresAt: Date; attempts: number } | null =
    null;
  readonly sessions = new Map<string, { userId: string; active: boolean }>();
  readonly refreshTokens = new Map<string, string>();

  async createPendingAccount(
    email: string,
    passwordHash: string,
    codeHash: Buffer,
    codeExpiresAt: Date,
  ): Promise<AuthAccount | null> {
    if (this.account) return null;
    this.account = {
      id: randomUUID(),
      email,
      passwordHash,
      emailVerified: false,
    };
    this.verification = {
      hash: codeHash,
      expiresAt: codeExpiresAt,
      attempts: 0,
    };
    return this.account;
  }

  async findAccountByEmail(email: string): Promise<AuthAccount | null> {
    return this.account?.email === email ? this.account : null;
  }

  async issueVerificationCode(
    email: string,
    codeHash: Buffer,
    codeExpiresAt: Date,
  ): Promise<boolean> {
    if (!this.account || this.account.email !== email) return false;
    if (this.account.emailVerified) return false;
    this.verification = {
      hash: codeHash,
      expiresAt: codeExpiresAt,
      attempts: 0,
    };
    return true;
  }

  async verifyEmailCode(userId: string, codeHash: Buffer): Promise<boolean> {
    if (
      !this.account ||
      this.account.id !== userId ||
      !this.verification ||
      this.verification.expiresAt <= new Date() ||
      this.verification.attempts >= 5
    ) {
      return false;
    }
    const matches =
      this.verification.hash.length === codeHash.length &&
      timingSafeEqual(this.verification.hash, codeHash);
    if (!matches) {
      this.verification.attempts += 1;
      return false;
    }
    this.account.emailVerified = true;
    this.verification = null;
    return true;
  }

  async createSession(
    userId: string,
    refreshTokenHash: Buffer,
    _expiresAt: Date,
  ): Promise<string> {
    const sessionId = randomUUID();
    this.sessions.set(sessionId, { userId, active: true });
    this.refreshTokens.set(refreshTokenHash.toString('hex'), sessionId);
    return sessionId;
  }

  async rotateSession(
    refreshTokenHash: Buffer,
    nextRefreshTokenHash: Buffer,
    expiresAt: Date,
  ): Promise<AuthPrincipal | null> {
    const hash = refreshTokenHash.toString('hex');
    const oldSessionId = this.refreshTokens.get(hash);
    const oldSession = oldSessionId ? this.sessions.get(oldSessionId) : null;
    if (!oldSession?.active || !this.account) return null;

    oldSession.active = false;
    this.refreshTokens.delete(hash);
    const sessionId = await this.createSession(
      oldSession.userId,
      nextRefreshTokenHash,
      expiresAt,
    );
    return {
      id: this.account.id,
      email: this.account.email,
      emailVerified: this.account.emailVerified,
      sessionId,
    };
  }

  async isSessionActive(userId: string, sessionId: string): Promise<boolean> {
    const session = this.sessions.get(sessionId);
    return Boolean(session?.active && session.userId === userId);
  }

  async revokeSession(
    userId: string,
    sessionId: string,
    refreshTokenHash: Buffer,
  ): Promise<void> {
    const hash = refreshTokenHash.toString('hex');
    const tokenSessionId = this.refreshTokens.get(hash);
    const session = tokenSessionId ? this.sessions.get(tokenSessionId) : null;
    if (tokenSessionId === sessionId && session?.userId === userId) {
      session.active = false;
    }
    this.refreshTokens.delete(hash);
  }
}

export class MemoryAuthMailer implements AuthMailer {
  sent: Array<{ email: string; code: string }> = [];

  async sendVerificationCode(email: string, code: string): Promise<void> {
    this.sent.push({ email, code });
  }
}
