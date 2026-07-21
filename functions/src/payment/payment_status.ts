/**
 * Payment lifecycle enums + transition rules (backend source of truth).
 *
 * Mirrors the Flutter domain enum
 * (`lib/features/payment/domain/enums/payment_status.dart`) but the SERVER is
 * authoritative: Firestore rules must forbid clients from writing payment
 * state. Only Cloud Functions may advance these statuses.
 */

/** Supported gateways. `none` = manual / unset. */
export enum PaymentProviderId {
  Click = "click",
  Payme = "payme",
  None = "none",
}

/** Full payment transaction lifecycle. */
export enum PaymentStatus {
  Created = "created",
  Pending = "pending",
  Processing = "processing",
  Paid = "paid",
  Escrow = "escrow",
  Completed = "completed",
  Cancelled = "cancelled",
  Refunded = "refunded",
  Failed = "failed",
  Closed = "closed",
}

/** Escrow hold lifecycle (funds held between paid and completed). */
export enum EscrowStatus {
  Held = "held",
  Released = "released",
  Refunded = "refunded",
  Cancelled = "cancelled",
}

/** Ledger / wallet movement types. */
export enum TransactionType {
  Payment = "payment",
  Refund = "refund",
  EscrowHold = "escrow_hold",
  EscrowRelease = "escrow_release",
  Commission = "commission",
  Withdrawal = "withdrawal",
  Adjustment = "adjustment",
}

/**
 * Allowed status transitions. The happy path is:
 *   created → pending → processing → paid → escrow → completed → closed
 * Side paths (cancel / fail / refund) are permitted only from listed states.
 */
export const ALLOWED_TRANSITIONS: Readonly<
  Record<PaymentStatus, ReadonlyArray<PaymentStatus>>
> = {
  [PaymentStatus.Created]: [
    PaymentStatus.Pending,
    PaymentStatus.Cancelled,
    PaymentStatus.Failed,
  ],
  [PaymentStatus.Pending]: [
    PaymentStatus.Processing,
    PaymentStatus.Cancelled,
    PaymentStatus.Failed,
  ],
  [PaymentStatus.Processing]: [
    PaymentStatus.Paid,
    PaymentStatus.Cancelled,
    PaymentStatus.Failed,
  ],
  [PaymentStatus.Paid]: [PaymentStatus.Escrow, PaymentStatus.Refunded],
  [PaymentStatus.Escrow]: [
    PaymentStatus.Completed,
    PaymentStatus.Refunded,
    PaymentStatus.Cancelled,
  ],
  [PaymentStatus.Completed]: [PaymentStatus.Closed],
  [PaymentStatus.Cancelled]: [],
  [PaymentStatus.Refunded]: [],
  [PaymentStatus.Failed]: [],
  [PaymentStatus.Closed]: [],
};

/** Whether `to` is a legal next state from `from`. */
export function canTransition(from: PaymentStatus, to: PaymentStatus): boolean {
  return ALLOWED_TRANSITIONS[from]?.includes(to) ?? false;
}
