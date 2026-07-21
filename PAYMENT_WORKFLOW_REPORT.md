# PAYMENT_WORKFLOW_REPORT.md

**Date:** 2026-07-21  
**Project:** Shaxsiy Advokat V2  
**Scope:** Payment transaction lifecycle (state machine) — no gateway / UI / app wiring

## Summary

Implemented an in-memory payment workflow state machine with validated transitions, immutable history entries, escrow / timeline / wallet-transaction models, gateway interfaces (Click / Payme / PaymentGateway), and repository method contracts. No Click/Payme APIs, no UI changes, no existing case-payment behavior changes.

---

## Created / updated files

### Created

```
lib/features/payment/domain/exceptions/invalid_payment_transition_exception.dart
lib/features/payment/domain/workflow/payment_transition_rules.dart
lib/features/payment/domain/services/payment_workflow_service.dart
lib/features/payment/domain/models/payment_history_entry.dart
lib/features/payment/domain/models/timeline.dart
lib/features/payment/domain/models/escrow.dart
lib/features/payment/domain/models/wallet_transaction.dart
lib/features/payment/domain/models/payment_transition_result.dart
lib/features/payment/domain/repositories/payment_lifecycle_repository.dart
lib/features/payment/domain/providers/payment_gateway.dart
lib/features/payment/domain/providers/click_provider.dart
lib/features/payment/domain/providers/payme_provider.dart
PAYMENT_WORKFLOW_REPORT.md
```

### Updated

```
lib/features/payment/domain/enums/payment_status.dart   ← full lifecycle states
lib/features/payment/domain/models/payment.dart         ← copyWith + Payment.created
lib/features/payment/data/constants/payment_collections.dart
```

Existing presentation, case ledger, and simulated processor: **unchanged**.

---

## State diagram

```mermaid
stateDiagram-v2
    [*] --> created
    created --> pending
    created --> cancelled
    created --> failed

    pending --> processing
    pending --> cancelled
    pending --> failed

    processing --> paid
    processing --> cancelled
    processing --> failed

    paid --> escrow
    paid --> refunded

    escrow --> completed
    escrow --> refunded
    escrow --> cancelled

    completed --> closed

    closed --> [*]
    cancelled --> [*]
    refunded --> [*]
    failed --> [*]
```

Happy path:

`created → pending → processing → paid → escrow → completed → closed`

---

## Payment lifecycle

| Step | Transition | Meaning |
|------|------------|---------|
| 1 | → created | Payment record created (`Payment.created`) |
| 2 | created → pending | Ready for gateway / client action |
| 3 | pending → processing | Provider / client payment in progress |
| 4 | processing → paid | Funds confirmed received |
| 5 | paid → escrow | Funds held pending case completion |
| 6 | escrow → completed | Escrow released to lawyer wallet |
| 7 | completed → closed | Lifecycle finished |

Side paths: `cancelled`, `failed`, `refunded` from allowed source states only. Invalid transitions throw `InvalidPaymentTransitionException`.

Every successful transition produces an immutable `PaymentHistoryEntry` via `PaymentWorkflowService`.

---

## Escrow lifecycle

| EscrowStatus | When |
|--------------|------|
| `held` | After `paid → escrow` (`createEscrow`) |
| `released` | On `escrow → completed` (`releaseEscrow`) |
| `cancelled` | Escrow cancelled with payment |
| `refunded` | Escrow returned on refund |

Models: `Escrow`, repository methods `createEscrow` / `releaseEscrow` (signatures only).

---

## Firestore collections (constants)

| Constant | Name |
|----------|------|
| `PaymentCollections.payments` | `payments` |
| `PaymentCollections.paymentHistory` | `payment_history` |
| `PaymentCollections.escrow` | `escrow` |
| `PaymentCollections.walletTransactions` | `wallet_transactions` |

No Firestore writes implemented in this task.

---

## Repository methods (`PaymentLifecycleRepository`)

- `createPayment()`
- `updateStatus()`
- `getPayment()`
- `getTimeline()`
- `createEscrow()`
- `releaseEscrow()`
- `cancelPayment()`
- `refundPayment()`

---

## Future Click integration point

1. Implement `ClickProvider` (`implements PaymentGateway`).
2. On `pending → processing`, call `ClickProvider.createPayment`.
3. On webhook / poll success, `PaymentWorkflowService.markPaid` then `markEscrow`.
4. Persist via `PaymentLifecycleRepository.updateStatus` + history.
5. Secrets via Cloud Functions / Secret Manager — never in Flutter.

---

## Future Payme integration point

1. Implement `PaymeProvider` (`implements PaymentGateway`).
2. Same transition hooks as Click; swap provider by `PaymentProvider.payme`.
3. Map Payme callback statuses → `markPaid` / `markFailed` / `markRefunded`.
4. No change to state machine rules — only the gateway adapter differs.

---

## Analyze status

**SUCCESS** — `flutter analyze lib/features/payment` → `No issues found!`

## Existing app

No payment UI, case ledger, auth, navigation, or Firestore rules modified. Workflow is domain-only and not wired into the app.
