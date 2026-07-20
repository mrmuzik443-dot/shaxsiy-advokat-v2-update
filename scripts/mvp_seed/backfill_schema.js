/**
 * Shaxsiy Advokat v2 — additive schema backfill
 * ============================================================================
 * Extends EXISTING `legal_requests`, `lawyers`, and `payments` documents with
 * the CRM/Admin/Analytics-ready fields below, WITHOUT touching any existing
 * field, collection, document ID, or business logic. Only fields that are
 * currently missing on a document are written (uses `set(..., {merge:true})`
 * with per-field presence checks) — nothing is overwritten or removed.
 *
 * legal_requests: invitedLawyerIds, assignedLawyerIds, rejectedLawyerIds,
 *                 unreadClient, unreadLawyer   (arrays/counters default to
 *                 their neutral value — [] / 0 — when absent)
 * lawyers:        profileCompletion            (defaults to 0 when absent;
 *                 the app already recomputes + persists the real value on
 *                 every profile save, this only backfills OLD docs that
 *                 predate that field)
 * payments:       requestedBy, requestedAt, paidAt, paymentMethod, currency
 *                 (derived from each entry's own existing createdBy/method/
 *                 createdAt where possible, otherwise left at safe neutral
 *                 defaults)
 *
 * USAGE
 *   cd scripts/mvp_seed
 *   npm install   (only needed once — reuses the same package.json)
 *   node backfill_schema.js /absolute/path/to/serviceAccountKey.json
 *
 * Safe to re-run: documents that already have all target fields are skipped.
 * ============================================================================
 */

'use strict';

const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = process.argv[2] || process.env.SERVICE_ACCOUNT_PATH;
if (!serviceAccountPath) {
  console.error(
    'Usage: node backfill_schema.js /absolute/path/to/serviceAccountKey.json\n' +
      '   or: set SERVICE_ACCOUNT_PATH env var to the key file path.',
  );
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.resolve(serviceAccountPath))),
});

const db = admin.firestore();

async function commitInBatches(updates) {
  const CHUNK = 400; // Firestore batch limit is 500 writes.
  let committed = 0;
  for (let i = 0; i < updates.length; i += CHUNK) {
    const batch = db.batch();
    for (const { ref, data } of updates.slice(i, i + CHUNK)) {
      batch.set(ref, data, { merge: true });
    }
    await batch.commit();
    committed += updates.slice(i, i + CHUNK).length;
  }
  return committed;
}

async function backfillLegalRequests() {
  const snapshot = await db.collection('legal_requests').get();
  const updates = [];

  for (const doc of snapshot.docs) {
    const data = doc.data();
    const patch = {};

    if (!Array.isArray(data.invitedLawyerIds)) {
      // Best-effort reconstruction from fields that already exist, so
      // historical data isn't just reset to empty.
      const inferred = new Set();
      if (typeof data.lawyerId === 'string' && data.lawyerId) inferred.add(data.lawyerId);
      if (typeof data.targetLawyerId === 'string' && data.targetLawyerId) inferred.add(data.targetLawyerId);
      if (Array.isArray(data.rejectedLawyerIds)) {
        data.rejectedLawyerIds.forEach((id) => id && inferred.add(id));
      }
      patch.invitedLawyerIds = [...inferred];
    }
    if (!Array.isArray(data.assignedLawyerIds)) {
      patch.assignedLawyerIds =
        typeof data.lawyerId === 'string' && data.lawyerId ? [data.lawyerId] : [];
    }
    if (!Array.isArray(data.rejectedLawyerIds)) {
      patch.rejectedLawyerIds = [];
    }
    if (typeof data.unreadClient !== 'number') {
      patch.unreadClient = 0;
    }
    if (typeof data.unreadLawyer !== 'number') {
      patch.unreadLawyer = 0;
    }

    if (Object.keys(patch).length > 0) {
      updates.push({ ref: doc.ref, data: patch });
    }
  }

  const committed = await commitInBatches(updates);
  console.log(`legal_requests: inspected ${snapshot.size}, backfilled ${committed}`);
}

async function backfillLawyers() {
  const snapshot = await db.collection('lawyers').get();
  const updates = [];

  for (const doc of snapshot.docs) {
    const data = doc.data();
    if (typeof data.profileCompletion !== 'number') {
      // The app recomputes + saves the real value on every profile edit;
      // this only seeds a neutral default for docs that predate the field.
      const fallback = data.profileCompleted === true ? 100 : 0;
      updates.push({ ref: doc.ref, data: { profileCompletion: fallback } });
    }
  }

  const committed = await commitInBatches(updates);
  console.log(`lawyers: inspected ${snapshot.size}, backfilled ${committed}`);
}

async function backfillPayments() {
  const snapshot = await db.collection('payments').get();
  const updates = [];

  for (const doc of snapshot.docs) {
    const data = doc.data();
    const patch = {};

    if (typeof data.requestedBy !== 'string') {
      patch.requestedBy = data.createdBy === 'lawyer' ? data.lawyerId || '' : '';
    }
    if (data.requestedAt === undefined) {
      patch.requestedAt = data.createdBy === 'lawyer' ? data.createdAt ?? null : null;
    }
    if (data.paidAt === undefined) {
      patch.paidAt = data.createdBy === 'client' ? data.createdAt ?? null : null;
    }
    if (typeof data.paymentMethod !== 'string') {
      patch.paymentMethod = data.method || '';
    }
    if (typeof data.currency !== 'string') {
      patch.currency = 'UZS';
    }

    if (Object.keys(patch).length > 0) {
      updates.push({ ref: doc.ref, data: patch });
    }
  }

  const committed = await commitInBatches(updates);
  console.log(`payments: inspected ${snapshot.size}, backfilled ${committed}`);
}

async function main() {
  console.log('Backfilling legal_requests...');
  await backfillLegalRequests();
  console.log('Backfilling lawyers...');
  await backfillLawyers();
  console.log('Backfilling payments...');
  await backfillPayments();
  console.log('\nDone. No existing fields were modified or removed.');
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('\nBackfill failed:', error);
    process.exit(1);
  });
