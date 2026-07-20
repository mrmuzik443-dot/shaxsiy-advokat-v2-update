# MVP demo data seeder — `shaxsiy-advokat-v2`

This script populates the **existing production Firestore schema** with
realistic multi-week demo data using the Firebase Admin SDK. It does **not**
change any collection names, document shapes, or business rules — every
field it writes mirrors exactly what the Flutter app itself writes (each
writer function in `seed.js` links back to the Dart file it mirrors).

## What it creates

| Data | Details |
|---|---|
| Firebase Auth users | 4 lawyers + 6 clients, real phone-number accounts (loggable in later via the normal OTP flow) |
| `lawyers/{uid}` | Full profiles: services/prices, regions/districts, specializations, documents metadata, license, rating, completion %. One lawyer (`+998996646300`) is intentionally left under 80% complete + `pending` status to demonstrate the locked-dashboard / admin-approval flow. |
| `users/{uid}` | 6 client profiles |
| `legal_requests/{id}` | 25 cases covering every status: `waiting_for_offers` (3), `pending`/lawyer invited (3), `lawyer_rejected` (2), `active` (8, split across payment-pending / payment-requested / partially-paid / fully-paid), `completed` (7, some rated, some not), `Bekor qilingan`/cancelled (2) |
| `conversations/{caseId}` + `messages` | Chat threads ranging from a single lawyer greeting to 11-message conversations, including voice/image placeholder messages. First message is always from the lawyer, per the app's business rule. |
| `legal_requests/{id}/tasks` | CRM tasks — some cases have none, one, or several (mix of done/todo) |
| `payments/{id}` | Append-only ledger entries: requested-only, partially paid, and fully paid scenarios |
| `notifications/{id}` | ~70 notifications across both roles, mixed read/unread, deep-linking to the correct screens |
| `ratings/{id}` | 5 completed-case reviews, with the lawyer's `averageRating`/`reviewCount` updated accordingly |
| `calendar_events/{id}` | A few "today" events for one lawyer (non-empty `Bugungi rejalar`) and none for two others (tests the empty state) |
| `_counters/caseNumber` | Left consistent with the number of accepted/completed/cancelled cases created |

## Prerequisites

1. **Node.js 18+**
2. A **Firebase service-account key** for the `shaxsiy-advokat-v2` project with
   Firestore + Firebase Authentication admin rights:
   Firebase Console → ⚙️ Project settings → Service accounts → **Generate new
   private key**.
   - ⚠️ Treat this file like a password. Never commit it to git. Delete it
     once you're done running the script.

## Run it

```bash
cd scripts/mvp_seed
npm install
node seed.js /absolute/path/to/serviceAccountKey.json
```

(or set `SERVICE_ACCOUNT_PATH` as an env var instead of passing it as an argument.)

The script prints progress per case and a final summary (lawyers, clients,
case counts per status, messages, tasks, payments, notifications, ratings).

## Re-running

The script is safe to re-run: every case/message/task/payment/notification/
rating/calendar-event uses a fixed, deterministic ID (`mvp_case_01`,
`mvp_pay_003`, ...), so a second run overwrites the same demo documents
instead of duplicating them. Lawyer/client Auth accounts are looked up by
phone number first, so accounts are only created once.

## Schema extension fields (CRM/Admin/Analytics-ready)

`seed.js` also populates these additive fields, mirrored from the app's own
write paths (`accept_legal_request_case_service.dart`,
`create_legal_request.dart`, `firestore_legal_request_repository.dart`,
`case_payment.dart`):

- `legal_requests.invitedLawyerIds` / `assignedLawyerIds` / `rejectedLawyerIds`
- `legal_requests.unreadClient` / `unreadLawyer`
- `lawyers.profileCompletion`
- `payments.requestedBy` / `requestedAt` / `paidAt` / `paymentMethod` / `currency`

### Backfilling existing (already-seeded) documents

If you already have live documents from before this schema extension, run:

```bash
node backfill_schema.js /absolute/path/to/serviceAccountKey.json
```

This only **adds** the fields above where missing — it never overwrites or
removes any existing field, and is safe to re-run.

## After seeding

Every screen in the app (dashboards, Cabinet, directory, search, payments,
notifications) reads these collections live via Firestore streams/queries —
nothing needs to be restarted or recalculated. Just open the app and log in
with any of the seeded phone numbers via the normal OTP flow.
