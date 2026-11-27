import { randomUUID, timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

export interface AuthAccount {
  id: string;
  email: string;
  passwordHash: string;
  emailVerified: boolean;
}

export interface AuthPrincipal {
  id: string;
  email: string;
  emailVerified: boolean;
  sessionId: string;
}

export interface AuthStore {
  createPendingAccount(
    email: string,
    passwordHash: string,
    codeHash: Buffer,
    codeExpiresAt: Date,
  ): Promise<AuthAccount | null>;
  findAccountByEmail(email: string): Promise<AuthAccount | null>;
  issueVerificationCode(
    email: string,
    codeHash: Buffer,
    codeExpiresAt: Date,
  ): Promise<boolean>;
  verifyEmailCode(userId: string, codeHash: Buffer): Promise<boolean>;
  createSession(
    userId: string,
    refreshTokenHash: Buffer,
    expiresAt: Date,
  ): Promise<string>;
  rotateSession(
    refreshTokenHash: Buffer,
    nextRefreshTokenHash: Buffer,
    expiresAt: Date,
  ): Promise<AuthPrincipal | null>;
  isSessionActive(userId: string, sessionId: string): Promise<boolean>;
  revokeSession(
    userId: string,
    sessionId: string,
    refreshTokenHash: Buffer,
  ): Promise<void>;
}

interface UserRow {
  id: string;
  email: string;
  password_hash: string;
  email_verified_at: Date | null;
}

function mapAccount(row: UserRow): AuthAccount {
  return {
    id: row.id,
    email: row.email,
    passwordHash: row.password_hash,
    emailVerified: row.email_verified_at !== null,
  };
}

export class PostgresAuthStore implements AuthStore {
  constructor(private readonly pool: Pool) {}

  async createPendingAccount(
    email: string,
    passwordHash: string,
    codeHash: Buffer,
    codeExpiresAt: Date,
  ): Promise<AuthAccount | null> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const inserted = await client.query<UserRow>(
        `INSERT INTO app_users (id, email, password_hash)
         VALUES ($1, $2, $3)
         ON CONFLICT DO NOTHING
         RETURNING id, email, password_hash, email_verified_at`,
        [randomUUID(), email, passwordHash],
      );
      if (!inserted.rowCount) {
        await client.query('ROLLBACK');
        return null;
      }

      const account = inserted.rows[0]!;
      await client.query(
        `INSERT INTO email_verification_codes (user_id, code_hash, expires_at)
         VALUES ($1, $2, $3)`,
        [account.id, codeHash, codeExpiresAt],
      );
      await client.query('COMMIT');
      return mapAccount(account);
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  async findAccountByEmail(email: string): Promise<AuthAccount | null> {
    const result = await this.pool.query<UserRow>(
      `SELECT id, email, password_hash, email_verified_at
       FROM app_users WHERE lower(email) = $1`,
      [email],
    );
    const row = result.rows[0];
    return row ? mapAccount(row) : null;
  }

  async issueVerificationCode(
    email: string,
    codeHash: Buffer,
    codeExpiresAt: Date,
  ): Promise<boolean> {
    const result = await this.pool.query(
      `INSERT INTO email_verification_codes (user_id, code_hash, expires_at)
       SELECT id, $2, $3 FROM app_users
       WHERE lower(email) = $1 AND email_verified_at IS NULL
       ON CONFLICT (user_id) DO UPDATE
       SET code_hash = EXCLUDED.code_hash,
           expires_at = EXCLUDED.expires_at,
           attempts = 0,
           created_at = now()
       WHERE email_verification_codes.created_at < now() - interval '60 seconds'
       RETURNING user_id`,
      [email, codeHash, codeExpiresAt],
    );
    return Boolean(result.rowCount);
  }

  async verifyEmailCode(userId: string, codeHash: Buffer): Promise<boolean> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const result = await client.query<{ code_hash: Buffer; attempts: number }>(
        `SELECT c.code_hash, c.attempts
         FROM email_verification_codes c
         JOIN app_users u ON u.id = c.user_id
         WHERE c.user_id = $1
           AND c.expires_at > now()
           AND c.attempts < 5
           AND u.email_verified_at IS NULL
         FOR UPDATE OF c`,
        [userId],
      );
      const row = result.rows[0];
      if (!row) {
        await client.query('COMMIT');
        return false;
      }

      const matches =
        row.code_hash.length === codeHash.length &&
        timingSafeEqual(row.code_hash, codeHash);
      if (!matches) {
        await client.query(
          `UPDATE email_verification_codes
           SET attempts = attempts + 1 WHERE user_id = $1`,
          [userId],
        );
        await client.query('COMMIT');
        return false;
      }

      await client.query(
        'UPDATE app_users SET email_verified_at = now(), updated_at = now() WHERE id = $1',
        [userId],
      );
      await client.query(
        'DELETE FROM email_verification_codes WHERE user_id = $1',
        [userId],
      );
      await client.query('COMMIT');
      return true;
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  async createSession(
    userId: string,
    refreshTokenHash: Buffer,
    expiresAt: Date,
  ): Promise<string> {
    const id = randomUUID();
    await this.pool.query(
      `INSERT INTO auth_sessions (id, user_id, refresh_token_hash, expires_at)
       VALUES ($1, $2, $3, $4)`,
      [id, userId, refreshTokenHash, expiresAt],
    );
    return id;
  }

  async rotateSession(
    refreshTokenHash: Buffer,
    nextRefreshTokenHash: Buffer,
    expiresAt: Date,
  ): Promise<AuthPrincipal | null> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const result = await client.query<{
        id: string;
        user_id: string;
        email: string;
        email_verified_at: Date | null;
      }>(
        `SELECT s.id, s.user_id, u.email, u.email_verified_at
         FROM auth_sessions s
         JOIN app_users u ON u.id = s.user_id
         WHERE s.refresh_token_hash = $1
           AND s.revoked_at IS NULL
           AND s.expires_at > now()
         FOR UPDATE OF s`,
        [refreshTokenHash],
      );
      const session = result.rows[0];
      if (!session) {
        await client.query('COMMIT');
        return null;
      }

      await client.query(
        'UPDATE auth_sessions SET revoked_at = now() WHERE id = $1',
        [session.id],
      );
      const nextSessionId = randomUUID();
      await client.query(
        `INSERT INTO auth_sessions (id, user_id, refresh_token_hash, expires_at)
         VALUES ($1, $2, $3, $4)`,
        [nextSessionId, session.user_id, nextRefreshTokenHash, expiresAt],
      );
      await client.query('COMMIT');
      return {
        id: session.user_id,
        email: session.email,
        emailVerified: session.email_verified_at !== null,
        sessionId: nextSessionId,
      };
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  async isSessionActive(userId: string, sessionId: string): Promise<boolean> {
    const result = await this.pool.query(
      `SELECT 1 FROM auth_sessions
       WHERE id = $1 AND user_id = $2
         AND revoked_at IS NULL AND expires_at > now()`,
      [sessionId, userId],
    );
    return Boolean(result.rowCount);
  }

  async revokeSession(
    userId: string,
    sessionId: string,
    refreshTokenHash: Buffer,
  ): Promise<void> {
    await this.pool.query(
      `UPDATE auth_sessions SET revoked_at = now()
       WHERE user_id = $1 AND id = $2
         AND refresh_token_hash = $3 AND revoked_at IS NULL`,
      [userId, sessionId, refreshTokenHash],
    );
  }
}
