# PAYMENT_FOUNDATION_REPORT.md

**Date:** 2026-07-21  
**Project:** Shaxsiy Advokat V2  
**Scope:** Provider-independent payment architecture foundation only

## Summary

Added domain models, enums, repository/service interfaces, and Firestore collection name constants under `lib/features/payment/`. No Click/Payme/Uzum integration, no UI, no business logic, no changes to existing case-payment flows.

Existing case ledger (`CasePayment`, `PaymentProcessor`, `SimulatedPaymentProcessor`, presentation pages) is **untouched**.

---

## Created files

```
lib/features/payment/domain/enums/payment_status.dart
lib/features/payment/domain/enums/transaction_type.dart
lib/features/payment/domain/enums/withdrawal_status.dart
lib/features/payment/domain/enums/payment_provider.dart
lib/features/payment/domain/models/payment.dart
lib/features/payment/domain/models/transaction.dart
lib/features/payment/domain/models/invoice.dart
lib/features/payment/domain/models/lawyer_balance.dart
lib/features/payment/domain/models/withdrawal_request.dart
lib/features/payment/domain/repositories/payment_repository.dart
lib/features/payment/domain/repositories/transaction_repository.dart
lib/features/payment/domain/repositories/wallet_repository.dart
lib/features/payment/domain/services/payment_service.dart
lib/features/payment/domain/services/wallet_service.dart
lib/features/payment/data/constants/payment_collections.dart
PAYMENT_FOUNDATION_REPORT.md
```

---

## Folder structure

```
lib/features/payment/
├── data/
│   ├── constants/
│   │   ├── payment_collections.dart   ← NEW
│   │   └── payment_status.dart        ← existing (case ledger strings)
│   ├── models/                        ← existing CasePayment
│   ├── repositories/                  ← existing
│   └── services/                      ← existing simulated processor
├── domain/
│   ├── enums/                         ← NEW
│   ├── models/                        ← NEW (Payment, Transaction, …)
│   ├── repositories/                  ← NEW interfaces (+ existing CasePaymentRepository)
│   ├── services/                      ← NEW interfaces (+ existing PaymentProcessor)
│   └── entities/                      ← existing PaymentResult
└── presentation/                      ← existing UI (unchanged)
```

Clean-architecture layers for the foundation: **domain** (models, enums, repository & service contracts) + **data** (collection constants only). No new presentation.

---

## Firestore architecture

Constants in `PaymentCollections` (names only — no reads/writes):

| Constant       | Collection     | Planned role                                      |
|----------------|----------------|---------------------------------------------------|
| `payments`     | `payments`     | Payment records (also used today as case ledger)  |
| `transactions` | `transactions` | Wallet ledger movements                           |
| `wallets`      | `wallets`      | Lawyer balance documents                          |
| `withdrawals`  | `withdrawals`  | Withdrawal requests                               |
| `invoices`     | `invoices`     | Payable invoices                                  |

**Note:** `payments` already backs the append-only case ledger via `CaseCollections.payments`. Future gateway wiring must not break that ledger without an explicit migration plan.

---

## Enums

| Enum               | Values                                              |
|--------------------|-----------------------------------------------------|
| `PaymentStatus`    | pending, processing, completed, failed, cancelled, refunded |
| `TransactionType`  | payment, refund, withdrawal, commission, adjustment |
| `WithdrawalStatus` | pending, approved, rejected, paid, cancelled        |
| `PaymentProvider`  | click, payme, uzum, none (CLICK / PAYME / UZUM / NONE) |

`PaymentStatus` **enum** (domain) is separate from existing `PaymentStatus` **string constants** (`data/constants/payment_status.dart`) used by the case ledger. Do not import both without a prefix.

---

## Future payment flow

1. Create `Invoice` for a case/service amount.
2. Client starts payment via `PaymentService.initiatePayment` with `PaymentProvider` (CLICK / PAYME / UZUM).
3. Gateway adapter (not built) returns external id → persist `Payment` (`pending` → `processing` → `completed` / `failed`).
4. On success: write `Transaction`, credit lawyer `wallets` / `LawyerBalance`.
5. Optional: lawyer `WithdrawalRequest` via `WalletService`.

No gateway code exists yet.

---

## Wallet architecture

- **`wallets`** — per-lawyer balance (`LawyerBalance`: available, pending, currency).
- **`transactions`** — append-only movements (`Transaction` + `TransactionType`).
- **`withdrawals`** — payout requests (`WithdrawalRequest` + `WithdrawalStatus`).
- Access via `WalletRepository` / `WalletService` interfaces only (unimplemented).

---

## Explicit non-goals (this task)

- No Click / Payme / Uzum SDKs or HTTP clients
- No UI
- No Firestore repository implementations
- No changes to existing payment pages, processors, or case ledger
- No Firestore rules changes

---

## Analyze status

**SUCCESS** — `flutter analyze lib/features/payment` → `No issues found!`

## Existing app functionality

No existing payment UI, processors, case ledger, auth, navigation, or Firestore rules were modified for this task. Only new foundation files were added under `lib/features/payment/domain/` and `payment_collections.dart`.
