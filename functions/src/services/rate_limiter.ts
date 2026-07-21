/**
 * Rate limiter stub.
 * Will throttle OTP / SMS requests by phone and IP later.
 */

export interface RateLimitCheckRequest {
  key: string;
  maxRequests: number;
  windowSeconds: number;
}

export interface RateLimitCheckResult {
  allowed: boolean;
  remaining: number;
  retryAfterSeconds?: number;
}

/**
 * Empty rate limiter — no persistence or enforcement yet.
 */
export class RateLimiter {
  async check(_request: RateLimitCheckRequest): Promise<RateLimitCheckResult> {
    throw new Error("RateLimiter.check not implemented yet.");
  }

  async hit(_key: string): Promise<void> {
    throw new Error("RateLimiter.hit not implemented yet.");
  }
}
