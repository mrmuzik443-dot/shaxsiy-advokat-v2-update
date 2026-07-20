/**
 * Shaxsiy Advokat v2 — ONE-TIME MVP database reset
 * ============================================================================
 * Deletes ALL documents (recursively, including subcollections such as
 * conversations/{id}/messages and legal_requests/{id}/tasks) from:
 *   users, lawyers, legal_requests, conversations, notifications, payments,
 *   ratings, calendar_events, _counters
 * and deletes the known demo Firebase Authentication users (by phone
 * number) so the project can be reseeded from a clean state.
 *
 * This does NOT touch Firestore security rules, indexes, Storage files, or
 * any other collection not listed above.
 *
 * USAGE
 *   node reset_database.js /absolute/path/to/serviceAccountKey.json
 * ============================================================================
 */

'use strict';

const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = process.argv[2] || process.env.SERVICE_ACCOUNT_PATH;
if (!serviceAccountPath) {
  console.error(
    'Usage: node reset_database.js /absolute/path/to/serviceAccountKey.json\n' +
      '   or: set SERVICE_ACCOUNT_PATH env var to the key file path.',
  );
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.resolve(serviceAccountPath))),
});

const auth = admin.auth();
const db = admin.firestore();

const COLLECTIONS_TO_WIPE = [
  'users',
  'lawyers',
  'legal_requests',
  'conversations',
  'notifications',
  'payments',
  'ratings',
  'calendar_events',
  '_counters',
];

// The exact demo phone numbers ever seeded for this MVP (lawyers + clients).
// Only accounts matching these numbers are deleted — no other Auth user in
// the project is touched.
const DEMO_PHONE_NUMBERS = [
  '+998948040800',
  '+998907456266',
  '+998996646300',
  '+998914430700',
  '+998951111111',
  '+998952222222',
  '+998953333333',
  '+998954444444',
  '+998955555555',
  '+998883021700',
];

async function wipeCollection(name) {
  const ref = db.collection(name);
  const snapshot = await ref.limit(1).get();
  if (snapshot.empty) {
    console.log(`  ${name}: already empty`);
    return 0;
  }
  await db.recursiveDelete(ref);
  const countSnapshot = await ref.get(); // sanity re-check (should be empty)
  console.log(`  ${name}: deleted (remaining=${countSnapshot.size})`);
  return countSnapshot.size;
}

async function deleteDemoAuthUsers() {
  let deleted = 0;
  const uidsToDelete = [];
  for (const phone of DEMO_PHONE_NUMBERS) {
    try {
      const user = await auth.getUserByPhoneNumber(phone);
      uidsToDelete.push(user.uid);
    } catch (error) {
      if (error.code !== 'auth/user-not-found') throw error;
    }
  }
  if (uidsToDelete.length > 0) {
    const result = await auth.deleteUsers(uidsToDelete);
    deleted = result.successCount;
    if (result.failureCount > 0) {
      console.error('  Some Auth deletions failed:', result.errors);
    }
  }
  console.log(`  Auth users deleted: ${deleted}/${DEMO_PHONE_NUMBERS.length} known demo numbers`);
  return deleted;
}

async function main() {
  console.log('Wiping Firestore collections...');
  let totalRemaining = 0;
  for (const name of COLLECTIONS_TO_WIPE) {
    totalRemaining += await wipeCollection(name);
  }

  console.log('\nDeleting demo Firebase Authentication users...');
  await deleteDemoAuthUsers();

  console.log('\n============================================================');
  console.log(
    totalRemaining === 0
      ? 'RESET COMPLETE — all listed collections are empty.'
      : `RESET FINISHED WITH WARNINGS — ${totalRemaining} documents remain, check logs above.`,
  );
  console.log('============================================================');
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('\nReset failed:', error);
    process.exit(1);
  });
