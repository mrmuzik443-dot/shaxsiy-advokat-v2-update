/**
 * Firestore persistence for the payment core (Admin SDK only).
 *
 * SECURITY: These collections are written ONLY here, inside Cloud Functions.
 * Firestore rules must deny all client writes to `payments`, `wallets`,
 * `escrow`, `transactions`, and `payment_history`.
 *
 * CONSISTENCY GUARANTEES:
 *  - Every status change goes through {@link runAtomicUpdate}, which commits
 *    payments + payment_history + escrow + transactions + wallets + the
 *    idempotency marker in ONE `runTransaction` (all-or-nothing).
 *  - Idempotency: a provider transaction id is processed at most once.
 *  - Optimistic concurrency: the transition is validated against the status
 *    freshly read inside the transaction, not a stale in-memory value.
 *
 * WARNING: `payments` is ALSO used by the live case-payment ledger written
 * from Flutter (`CaseCollections.payments`). Do NOT point production lifecycle
 * writes at `payments` without an explicit migration — the schemas differ.
 * Collection names are injectable so a migration can remap them.
 */

import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

import {
  AtomicPaymentResult,
  AtomicPaymentWrite,
  PaymentHistoryEntry,
  PaymentRecord,
} from "./payment_models";
import { canTransition } from "./payment_status";
import { InvalidPaymentStateError, PaymentNotFoundError } from "./payment_errors";

/** Firestore collection names managed exclusively by Cloud Functions. */
export interface PaymentCollectionNames {
  payments: string;
  paymentHistory: string;
  escrow: string;
  transactions: string;
  wallets: string;
  /** Idempotency ledger of processed provider transaction ids. */
  processedTransactions: string;
}

/** Default collection names (as specified by the payment-core task). */
export const DEFAULT_PAYMENT_COLLECTIONS: PaymentCollectionNames = {
  payments: "payments",
  paymentHistory: "payment_history",
  escrow: "escrow",
  transactions: "transactions",
  wallets: "wallets",
  processedTransactions: "processed_transactions",
};

/**
 * Persistence contract for the payment lifecycle.
 * Implemented by {@link FirestorePaymentRepository}; injected into
 * `PaymentService` so it can be faked in tests.
 */
export interface PaymentRepository {
  /** Creates the payment doc + its first history row atomically. */
  createPayment(
    record: PaymentRecord,
    initialHistory: PaymentHistoryEntry
  ): Promise<PaymentRecord>;

  getPayment(paymentId: string): Promise<PaymentRecord | null>;
  requirePayment(paymentId: string): Promise<PaymentRecord>;
  findByExternalId(externalId: string): Promise<PaymentRecord | null>;

  /**
   * Applies an atomic, idempotent, concurrency-checked payment update.
   * All writes in {@link AtomicPaymentWrite} succeed together or roll back.
   */
  runAtomicUpdate(write: AtomicPaymentWrite): Promise<AtomicPaymentResult>;
}

type Firestore = admin.firestore.Firestore;
const FieldValue = admin.firestore.FieldValue;

/** Firestore-backed repository. Constructed inside the Functions runtime. */
export class FirestorePaymentRepository implements PaymentRepository {
  private readonly db: Firestore;
  private readonly names: PaymentCollectionNames;

  constructor(
    db: Firestore = admin.firestore(),
    names: PaymentCollectionNames = DEFAULT_PAYMENT_COLLECTIONS
  ) {
    this.db = db;
    this.names = names;
  }

  async createPayment(
    record: PaymentRecord,
    initialHistory: PaymentHistoryEntry
  ): Promise<PaymentRecord> {
    const batch = this.db.batch();
    const paymentRef = this.db.collection(this.names.payments).doc(record.id);
    const historyRef = this.db
      .collection(this.names.paymentHistory)
      .doc(initialHistory.id);

    batch.set(paymentRef, {
      ...record,
      _createdAtServer: FieldValue.serverTimestamp(),
      _updatedAtServer: FieldValue.serverTimestamp(),
    });
    batch.set(historyRef, {
      ...initialHistory,
      _createdAtServer: FieldValue.serverTimestamp(),
    });

    await batch.commit();
    logger.info("payment.created", {
      paymentId: record.id,
      provider: record.provider,
      status: record.status,
      amount: record.amount,
      currency: record.currency,
    });
    return record;
  }

  async getPayment(paymentId: string): Promise<PaymentRecord | null> {
    const snap = await this.db
      .collection(this.names.payments)
      .doc(paymentId)
      .get();
    return snap.exists ? (snap.data() as PaymentRecord) : null;
  }

  async requirePayment(paymentId: string): Promise<PaymentRecord> {
    const payment = await this.getPayment(paymentId);
    if (!payment) {
      throw new PaymentNotFoundError(paymentId);
    }
    return payment;
  }

  async findByExternalId(externalId: string): Promise<PaymentRecord | null> {
    if (!externalId) return null;
    const query = await this.db
      .collection(this.names.payments)
      .where("externalId", "==", externalId)
      .limit(1)
      .get();
    return query.empty ? null : (query.docs[0].data() as PaymentRecord);
  }

  async runAtomicUpdate(
    write: AtomicPaymentWrite
  ): Promise<AtomicPaymentResult> {
    const paymentRef = this.db.collection(this.names.payments).doc(write.paymentId);
    const idemRef = write.idempotencyKey
      ? this.db
          .collection(this.names.processedTransactions)
          .doc(write.idempotencyKey)
      : null;

    return this.db.runTransaction<AtomicPaymentResult>(async (tx) => {
      // ---- READS (must precede all writes in a Firestore transaction) ----
      const snap = await tx.get(paymentRef);
      if (!snap.exists) {
        throw new PaymentNotFoundError(write.paymentId);
      }
      const current = snap.data() as PaymentRecord;

      let alreadyProcessed = false;
      if (idemRef) {
        const idemSnap = await tx.get(idemRef);
        alreadyProcessed = idemSnap.exists;
      }

      // ---- IDEMPOTENCY: duplicate → success, ZERO writes ----
      if (alreadyProcessed) {
        logger.info("payment.duplicate_ignored", {
          paymentId: write.paymentId,
          transactionId: write.idempotencyKey,
          status: current.status,
        });
        return { payment: current, alreadyProcessed: true };
      }

      const needsTransition = current.status !== write.toStatus;

      // ---- OPTIMISTIC CONCURRENCY: validate against freshly-read status ----
      if (needsTransition) {
        if (
          write.expectedFromStatus &&
          current.status !== write.expectedFromStatus
        ) {
          throw new InvalidPaymentStateError(current.status, write.toStatus);
        }
        if (!canTransition(current.status, write.toStatus)) {
          throw new InvalidPaymentStateError(current.status, write.toStatus);
        }
      }

      const now = Date.now();

      // ---- WRITES (atomic) ----
      if (needsTransition) {
        tx.update(paymentRef, {
          ...(write.paymentPatch ?? {}),
          status: write.toStatus,
          updatedAt: now,
          _updatedAtServer: FieldValue.serverTimestamp(),
        });

        const historyRef = this.db
          .collection(this.names.paymentHistory)
          .doc(write.history.id);
        tx.set(historyRef, {
          ...write.history,
          _createdAtServer: FieldValue.serverTimestamp(),
        });

        if (write.escrowCreate) {
          const eRef = this.db
            .collection(this.names.escrow)
            .doc(write.escrowCreate.id);
          tx.set(eRef, {
            ...write.escrowCreate,
            _createdAtServer: FieldValue.serverTimestamp(),
          });
        }

        if (write.escrowRelease) {
          const eRef = this.db
            .collection(this.names.escrow)
            .doc(write.escrowRelease.escrowId);
          tx.set(
            eRef,
            {
              status: write.escrowRelease.status,
              updatedAt: now,
              _updatedAtServer: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        }

        for (const t of write.transactions ?? []) {
          const tRef = this.db.collection(this.names.transactions).doc(t.id);
          tx.set(tRef, {
            ...t,
            _createdAtServer: FieldValue.serverTimestamp(),
          });
        }

        for (const w of write.wallets ?? []) {
          const wRef = this.db.collection(this.names.wallets).doc(w.walletId);
          tx.set(
            wRef,
            {
              ownerId: w.ownerId,
              ownerType: w.ownerType,
              currency: w.currency,
              availableBalance: FieldValue.increment(w.availableDelta ?? 0),
              pendingBalance: FieldValue.increment(w.pendingDelta ?? 0),
              escrowBalance: FieldValue.increment(w.escrowDelta ?? 0),
              updatedAt: now,
              _updatedAtServer: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        }
      }

      // Record idempotency marker in the SAME transaction as the effects.
      if (idemRef) {
        tx.set(idemRef, {
          paymentId: write.paymentId,
          transactionId: write.idempotencyKey,
          status: write.toStatus,
          processedAt: now,
          _createdAtServer: FieldValue.serverTimestamp(),
        });
      }

      const updated: PaymentRecord = {
        ...current,
        ...(write.paymentPatch ?? {}),
        status: needsTransition ? write.toStatus : current.status,
        updatedAt: needsTransition ? now : current.updatedAt,
      };

      logger.info("payment.transition", {
        paymentId: write.paymentId,
        fromStatus: current.status,
        toStatus: write.toStatus,
        applied: needsTransition,
        provider: current.provider,
        actorId: write.actorId,
        transactionId: write.idempotencyKey ?? null,
        historyId: write.history.id,
      });

      return { payment: updated, alreadyProcessed: false };
    });
  }
}
