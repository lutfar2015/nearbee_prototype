import {
  createHash,
  createHmac,
  randomBytes,
  randomInt,
  scrypt as scryptCallback,
  timingSafeEqual,
} from 'node:crypto';

const passwordKeyLength = 64;
const scryptOptions = {
  N: 32_768,
  r: 8,
  p: 1,
  maxmem: 128 * 1024 * 1024,
};

function deriveKey(password: string, salt: Buffer): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    scryptCallback(password, salt, passwordKeyLength, scryptOptions, (error, key) => {
      if (error) reject(error);
      else resolve(key as Buffer);
    });
  });
}

export async function hashPassword(password: string): Promise<string> {
  const salt = randomBytes(16);
  const derivedKey = await deriveKey(password, salt);
  return `scrypt$32768$${salt.toString('base64url')}$${derivedKey.toString('base64url')}`;
}

export async function verifyPassword(
  password: string,
  encoded: string,
): Promise<boolean> {
  const [algorithm, cost, saltValue, keyValue, ...extra] = encoded.split('$');
  if (
    algorithm !== 'scrypt' ||
    cost !== '32768' ||
    !saltValue ||
    !keyValue ||
    extra.length > 0
  ) {
    return false;
  }

  try {
    const salt = Buffer.from(saltValue, 'base64url');
    const expected = Buffer.from(keyValue, 'base64url');
    if (salt.length !== 16 || expected.length !== passwordKeyLength) return false;
    const actual = await deriveKey(password, salt);
    return timingSafeEqual(actual, expected);
  } catch {
    return false;
  }
}

export function newVerificationCode(): string {
  return randomInt(100_000, 1_000_000).toString();
}

export function hashVerificationCode(
  email: string,
  code: string,
  pepper: string,
): Buffer {
  return createHmac('sha256', pepper)
    .update(`${email}:${code}`)
    .digest();
}

export function hashRefreshToken(token: string): Buffer {
  return createHash('sha256').update(token).digest();
}

export function newRefreshToken(): string {
  return randomBytes(48).toString('base64url');
}
