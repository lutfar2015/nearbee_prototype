import { SignJWT, jwtVerify, type JWTPayload } from 'jose';

import type { AppConfig } from '../config.js';
import {
  hashPassword,
  hashRefreshToken,
  hashVerificationCode,
  newRefreshToken,
  newVerificationCode,
  verifyPassword,
} from './crypto.js';
import type { AuthMailer } from './mailer.js';
import type { AuthAccount, AuthPrincipal, AuthStore } from './store.js';

const accessTokenLifetimeSeconds = 15 * 60;
const refreshTokenLifetimeMs = 30 * 24 * 60 * 60 * 1000;
const verificationCodeLifetimeMs = 10 * 60 * 1000;

export class AuthError extends Error {
  constructor(
    readonly statusCode: number,
    readonly code: string,
  ) {
    super(code);
  }
}

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  emailVerified: boolean;
}

export class AuthService {
  private readonly jwtKey: Uint8Array;

  constructor(
    private readonly config: AppConfig,
    private readonly store: AuthStore,
    private readonly mailer: AuthMailer,
  ) {
    this.jwtKey = new TextEncoder().encode(config.JWT_SECRET);
  }

  async register(emailInput: string, password: string): Promise<TokenPair> {
    const email = normalizeEmail(emailInput);
    const passwordHash = await hashPassword(password);
    const code = newVerificationCode();
    const account = await this.store.createPendingAccount(
      email,
      passwordHash,
      hashVerificationCode(email, code, this.config.OTP_PEPPER),
      new Date(Date.now() + verificationCodeLifetimeMs),
    );
    if (!account) throw new AuthError(409, 'email_exists');

    const tokens = await this.issueTokens(account);
    try {
      await this.mailer.sendVerificationCode(email, code);
    } catch {
      throw new AuthError(503, 'email_delivery_unavailable');
    }
    return tokens;
  }

  async login(emailInput: string, password: string): Promise<TokenPair> {
    const account = await this.store.findAccountByEmail(normalizeEmail(emailInput));
    if (!account) {
      await hashPassword(password);
      throw new AuthError(401, 'invalid_credentials');
    }
    if (!(await verifyPassword(password, account.passwordHash))) {
      throw new AuthError(401, 'invalid_credentials');
    }
    return this.issueTokens(account);
  }

  async verifyEmail(
    userId: string,
    sessionId: string,
    emailInput: string,
    code: string,
  ): Promise<string> {
    const digest = hashVerificationCode(
      normalizeEmail(emailInput),
      code,
      this.config.OTP_PEPPER,
    );
    const verified = await this.store.verifyEmailCode(userId, digest);
    if (!verified) throw new AuthError(400, 'invalid_or_expired_code');

    const account = await this.store.findAccountByEmail(normalizeEmail(emailInput));
    if (!account || account.id !== userId) {
      throw new AuthError(401, 'invalid_credentials');
    }
    return this.accessToken(account, sessionId);
  }

  async resendVerification(emailInput: string): Promise<void> {
    const email = normalizeEmail(emailInput);
    const code = newVerificationCode();
    const issued = await this.store.issueVerificationCode(
      email,
      hashVerificationCode(email, code, this.config.OTP_PEPPER),
      new Date(Date.now() + verificationCodeLifetimeMs),
    );
    if (issued) {
      try {
        await this.mailer.sendVerificationCode(email, code);
      } catch {
        throw new AuthError(503, 'email_delivery_unavailable');
      }
    }
  }

  async refresh(refreshToken: string): Promise<TokenPair> {
    const nextRefreshToken = newRefreshToken();
    const principal = await this.store.rotateSession(
      hashRefreshToken(refreshToken),
      hashRefreshToken(nextRefreshToken),
      new Date(Date.now() + refreshTokenLifetimeMs),
    );
    if (!principal) throw new AuthError(401, 'invalid_refresh_token');

    return {
      accessToken: await this.accessToken(
        {
          id: principal.id,
          email: principal.email,
          emailVerified: principal.emailVerified,
        },
        principal.sessionId,
      ),
      refreshToken: nextRefreshToken,
      expiresIn: accessTokenLifetimeSeconds,
      emailVerified: principal.emailVerified,
    };
  }

  async logout(
    userId: string,
    sessionId: string,
    refreshToken: string,
  ): Promise<void> {
    await this.store.revokeSession(
      userId,
      sessionId,
      hashRefreshToken(refreshToken),
    );
  }

  async authenticate(token: string): Promise<AuthPrincipal> {
    let payload: JWTPayload;
    try {
      ({ payload } = await jwtVerify(token, this.jwtKey, {
        algorithms: ['HS256'],
      }));
    } catch (error) {
      throw new AuthError(401, 'invalid_access_token');
    }

    const userId = payload.sub;
    const sessionId = payload.sid;
    if (
      typeof userId !== 'string' ||
      typeof sessionId !== 'string' ||
      typeof payload.email !== 'string' ||
      typeof payload.emailVerified !== 'boolean'
    ) {
      throw new AuthError(401, 'invalid_access_token');
    }
    if (!(await this.store.isSessionActive(userId, sessionId))) {
      throw new AuthError(401, 'invalid_access_token');
    }
    return {
      id: userId,
      email: payload.email,
      emailVerified: payload.emailVerified,
      sessionId,
    };
  }

  async issueTokens(account: AuthAccount): Promise<TokenPair> {
    const refreshToken = newRefreshToken();
    const sessionId = await this.store.createSession(
      account.id,
      hashRefreshToken(refreshToken),
      new Date(Date.now() + refreshTokenLifetimeMs),
    );
    return {
      accessToken: await this.accessToken(account, sessionId),
      refreshToken,
      expiresIn: accessTokenLifetimeSeconds,
      emailVerified: account.emailVerified,
    };
  }

  private async accessToken(
    account: Pick<AuthAccount, 'id' | 'email' | 'emailVerified'>,
    sessionId: string,
  ): Promise<string> {
    return new SignJWT({
      email: account.email,
      emailVerified: account.emailVerified,
      sid: sessionId,
    })
      .setProtectedHeader({ alg: 'HS256' })
      .setSubject(account.id)
      .setIssuedAt()
      .setExpirationTime(`${accessTokenLifetimeSeconds}s`)
      .sign(this.jwtKey);
  }
}

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}
