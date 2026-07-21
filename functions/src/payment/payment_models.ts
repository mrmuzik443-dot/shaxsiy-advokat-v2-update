/**
 * Payment-core data shapes (transport + persistence DTOs).
 *
 * These are plain TypeScript types. Firestore serialization lives in
 * `payment_repository.ts`; providers translate to/from gateway payloads.
 */

import {
  EscrowStatus,
  PaymentProviderId,
  PaymentStatus,
  TransactionType,
} from "./payment_status";

/** Amount + ISO currency. Minor units recommended when real money is wired. */
export interface Money {
  /** Amount in the smallest currency unit is preferred for gateways.
   * TODO(payments): decide tiyin (minor units) vs UZS when Click/Payme wired. */
  amount: number;
  currency: string;
}

/** Persisted payment document. */
export interface PaymentRecord {
  id: string;
  status: PaymentStatus;
  provider: PaymentProviderId;
  amount: number;
  currency: string;
  payerId: string;
  payeeId: string;
  caseId: string;
  invoiceId: string;
  /** Gateway-side transaction id (filled after provider.createPayment). */
  externalId: string;
  escrowId: string;
  createdAt: number;
  updatedAt: number;
  metadata: Record<string, unknown>;
}

/** Input to PaymentService.createPayment. */
export interface CreatePaymentInput {
  provider: PaymentProviderId;
  amount: number;
  currency: string;
  payerId: string;
  payeeId: string;
  caseId?: string;
  invoiceId?: string;
  metadata?: Record<string, unknown>;
}

/** Result of creating a payment (server record + optional redirect). */
export interface CreatePaymentResult {
  payment: PaymentRecord;
  /** Hosted-checkout URL / deep link when a provider returns one. */
  redirectUrl?: string;
}

/** Normalized verification outcome. */
export interface VerifyPaymentResult {
  paymentId: string;
  status: PaymentStatus;
  externalId: string;
}

/** Immutable payment status-history record. */
export interface PaymentHistoryEntry {
  id: string;
  paymentId: string;
  fromStatus: PaymentStatus | null;
  toStatus: PaymentStatus;
  actorId: string;
  note: string;
  createdAt: number;
}

/** Escrow hold document. */
export interface EscrowRecord {
  id: string;
  paymentId: string;
  status: EscrowStatus;
  amount: number;
  currency: string;
  payerId: string;
  payeeId: string;
  createdAt: number;
  updatedAt: number;
}

/** Wallet ledger transaction (append-only). */
export interface TransactionRecord {
  id: string;
  walletId: string;
  paymentId: string;
  type: TransactionType;
  amount: number;
  currency: string;
  description: string;
  createdAt: number;
}

/** Raw inbound webhook, provider-agnostic. */
export interface RawWebhook {
  provider: PaymentProviderId;
  headers: Record<string, string | string[] | undefined>;
  /** Exact bytes as received — required for signature validation. */
  rawBody: Buffer;
  /** Parsed JSON body when available (providers may also use form/RPC). */
  body: unknown;
}

/** Normalized event a provider extracts from a webhook. */
export interface ProviderWebhookEvent {
  provider: PaymentProviderId;
  externalId: string;
  /**
   * Provider-side transaction id. Used as the idempotency key so a duplicate
   * webhook for the same transaction is processed at most once.
   */
  transactionId: string;
  /** Provider status mapped into our lifecycle. */
  status: PaymentStatus;
  /** Provider-native raw payload for auditing. */
  raw: unknown;
}

/** Result returned to the provider's webhook caller. */
export interface WebhookResult {
  handled: boolean;
  /** True when this webhook was a duplicate (already processed, no-op). */
  duplicate?: boolean;
  paymentId?: string;
  status?: PaymentStatus;
}

/** Signature validation payload handed to a provider. */
export interface SignaturePayload {
  headers: Record<string, string | string[] | undefined>;
  rawBody: Buffer;
  body: unknown;
}

/** Provider-side create result (before persistence merge). */
export interface ProviderCreateResult {
  externalId: string;
  redirectUrl?: string;
}

/** Provider-side verify result. */
export interface ProviderVerifyResult {
  externalId: string;
  status: PaymentStatus;
}

/** Provider-side cancel result. */
export interface ProviderCancelResult {
  externalId: string;
  status: PaymentStatus;
}

/** A single wallet balance mutation applied atomically (uses increments). */
export interface WalletMutation {
  walletId: string;
  ownerId: string;
  ownerType: "lawyer" | "platform";
  currency: string;
  availableDelta?: number;
  pendingDelta?: number;
  escrowDelta?: number;
}

/**
 * A single atomic payment update. All listed writes commit together inside one
 * Firestore `runTransaction` — payments + payment_history + escrow +
 * transactions + wallets + idempotency marker — or all roll back.
 */
export interface AtomicPaymentWrite {
  paymentId: string;
  toStatus: PaymentStatus;
  actorId: string;
  history: PaymentHistoryEntry;
  /** Optimistic guard: require the current DB status to equal this. */
  expectedFromStatus?: PaymentStatus;
  paymentPatch?: Partial<PaymentRecord>;
  escrowCreate?: EscrowRecord;
  escrowRelease?: { escrowId: string; status: EscrowStatus };
  transactions?: TransactionRecord[];
  wallets?: WalletMutation[];
  /** Provider transaction id; when present, dedupes duplicate processing. */
  idempotencyKey?: string;
}

/** Outcome of an atomic update. */
export interface AtomicPaymentResult {
  payment: PaymentRecord;
  /** True when the idempotency key was already processed (no writes made). */
  alreadyProcessed: boolean;
}
