/**
 * Shaxsiy Advokat v2 — post-seed validation
 * ============================================================================
 * Read-only sanity checks against the CURRENT production Firestore schema
 * (no schema is invented here — every field checked below is one already
 * written by seed.js / read by the Flutter app). Run this after
 * reset_database.js + seed.js to confirm the reseeded data is internally
 * consistent before handing the project back for manual QA.
 *
 * USAGE
 *   node verify_seed.js /absolute/path/to/serviceAccountKey.json
 * ============================================================================
 */

'use strict';

const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = process.argv[2] || process.env.SERVICE_ACCOUNT_PATH;
if (!serviceAccountPath) {
  console.error('Usage: node verify_seed.js /absolute/path/to/serviceAccountKey.json');
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.resolve(serviceAccountPath))),
});

const db = admin.firestore();
const errors = [];
const warn = (msg) => errors.push(msg);

// Mirrors lib/features/cabinet/data/constants/case_status.dart 1:1 — note
// `cancelled` is genuinely stored as the Uzbek literal "Bekor qilingan" in
// the current architecture (not an English key). This is intentional
// pre-existing behavior; verify_seed.js must not "fix" it.
// Mirrors CaseStatus — English technical values + legacy Uzbek cancelled.
const VALID_STATUSES = new Set([
  'waiting_for_offers',
  'pending',
  'lawyer_rejected',
  'active',
  'completed',
  'cancelled',
  'Bekor qilingan', // legacy
]);

async function main() {
  const [usersSnap, lawyersSnap, casesSnap, convSnap, paymentsSnap, notifSnap, ratingsSnap, calSnap] =
    await Promise.all([
      db.collection('users').get(),
      db.collection('lawyers').get(),
      db.collection('legal_requests').get(),
      db.collection('conversations').get(),
      db.collection('payments').get(),
      db.collection('notifications').get(),
      db.collection('ratings').get(),
      db.collection('calendar_events').get(),
    ]);

  const userIds = new Set(usersSnap.docs.map((d) => d.id));
  const lawyerIds = new Set(lawyersSnap.docs.map((d) => d.id));
  const caseIds = new Set(casesSnap.docs.map((d) => d.id));

  console.log('============================================================');
  console.log('COLLECTION COUNTS');
  console.log('============================================================');
  console.log(`  users:            ${usersSnap.size}`);
  console.log(`  lawyers:          ${lawyersSnap.size}`);
  console.log(`  legal_requests:   ${casesSnap.size}`);
  console.log(`  conversations:    ${convSnap.size}`);
  console.log(`  payments:         ${paymentsSnap.size}`);
  console.log(`  notifications:    ${notifSnap.size}`);
  console.log(`  ratings:          ${ratingsSnap.size}`);
  console.log(`  calendar_events:  ${calSnap.size}`);

  if (usersSnap.size !== 6) warn(`Expected 6 client users, found ${usersSnap.size}`);
  if (lawyersSnap.size !== 4) warn(`Expected 4 lawyers, found ${lawyersSnap.size}`);

  // ---- lawyers -------------------------------------------------------------
  const statusCounts = {};
  let totalMessages = 0;
  let totalTasks = 0;

  for (const doc of lawyersSnap.docs) {
    const d = doc.data();
    if (!d.firstName || !d.lastName) warn(`lawyers/${doc.id}: missing name`);
    if (typeof d.profileCompletion !== 'number' || d.profileCompletion < 90) {
      warn(`lawyers/${doc.id}: profileCompletion=${d.profileCompletion} (expected >=90)`);
    }
    if (d.status !== 'approved') warn(`lawyers/${doc.id}: status=${d.status} (expected approved)`);
    if (d.isVerified !== true) warn(`lawyers/${doc.id}: isVerified=${d.isVerified} (expected true)`);
    if (!Array.isArray(d.regions) || d.regions.length === 0) warn(`lawyers/${doc.id}: missing regions`);
    if (!Array.isArray(d.serviceList) || d.serviceList.length === 0) warn(`lawyers/${doc.id}: missing services`);
  }

  // ---- users (clients) ------------------------------------------------------
  for (const doc of usersSnap.docs) {
    const d = doc.data();
    if (!d.phoneNumber && !d.phone) warn(`users/${doc.id}: missing phone`);
    if (!d.firstName && !d.fullName) warn(`users/${doc.id}: missing name`);
  }

  // ---- legal_requests ---------------------------------------------------
  for (const doc of casesSnap.docs) {
    const d = doc.data();
    if (!VALID_STATUSES.has(d.status)) warn(`legal_requests/${doc.id}: invalid status "${d.status}"`);
    statusCounts[d.status] = (statusCounts[d.status] || 0) + 1;

    if (!d.clientId || !userIds.has(d.clientId)) {
      warn(`legal_requests/${doc.id}: clientId "${d.clientId}" does not reference an existing user`);
    }
    if (d.lawyerId && !lawyerIds.has(d.lawyerId)) {
      warn(`legal_requests/${doc.id}: lawyerId "${d.lawyerId}" does not reference an existing lawyer`);
    }
    if (!d.title || !d.category) {
      warn(`legal_requests/${doc.id}: missing title/category`);
    }
    if (!d.createdAt) warn(`legal_requests/${doc.id}: missing createdAt`);
    if (!Array.isArray(d.invitedLawyerIds)) warn(`legal_requests/${doc.id}: missing invitedLawyerIds array`);
    if (!Array.isArray(d.assignedLawyerIds)) warn(`legal_requests/${doc.id}: missing assignedLawyerIds array`);
    if (!Array.isArray(d.rejectedLawyerIds)) warn(`legal_requests/${doc.id}: missing rejectedLawyerIds array`);
    if (typeof d.unreadClient !== 'number' || typeof d.unreadLawyer !== 'number') {
      warn(`legal_requests/${doc.id}: missing unread counters`);
    }
  }

  // ---- conversations + messages ------------------------------------------
  for (const doc of convSnap.docs) {
    const d = doc.data();
    if (!caseIds.has(doc.id)) {
      warn(`conversations/${doc.id}: does not reference an existing legal_requests case`);
      continue;
    }
    const caseData = casesSnap.docs.find((c) => c.id === doc.id).data();
    if (d.clientId !== caseData.clientId) {
      warn(`conversations/${doc.id}: clientId mismatch with case`);
    }
    if (d.lawyerId !== caseData.lawyerId) {
      warn(`conversations/${doc.id}: lawyerId mismatch with case`);
    }
    const messages = await doc.ref.collection('messages').get();
    totalMessages += messages.size;
    if (messages.size === 0) {
      warn(`conversations/${doc.id}: has no messages`);
    }
  }

  // ---- tasks subcollection ------------------------------------------------
  for (const doc of casesSnap.docs) {
    const tasks = await doc.ref.collection('tasks').get();
    totalTasks += tasks.size;
  }

  // ---- payments -----------------------------------------------------------
  let paidTotal = 0;
  for (const doc of paymentsSnap.docs) {
    const d = doc.data();
    if (!caseIds.has(d.caseId)) warn(`payments/${doc.id}: caseId "${d.caseId}" not found`);
    if (!userIds.has(d.clientId)) warn(`payments/${doc.id}: clientId "${d.clientId}" not found`);
    if (!lawyerIds.has(d.lawyerId)) warn(`payments/${doc.id}: lawyerId "${d.lawyerId}" not found`);
    if (typeof d.amount !== 'number' || d.amount <= 0) warn(`payments/${doc.id}: invalid amount`);
    if (d.status === 'paid') paidTotal += d.amount;
  }

  // ---- notifications --------------------------------------------------------
  for (const doc of notifSnap.docs) {
    const d = doc.data();
    if (!d.recipientUid || (!userIds.has(d.recipientUid) && !lawyerIds.has(d.recipientUid))) {
      warn(`notifications/${doc.id}: recipientUid "${d.recipientUid}" not found among users/lawyers`);
    }
    if (d.caseId && !caseIds.has(d.caseId)) {
      warn(`notifications/${doc.id}: caseId "${d.caseId}" not found`);
    }
  }

  // ---- ratings --------------------------------------------------------------
  for (const doc of ratingsSnap.docs) {
    const d = doc.data();
    if (!caseIds.has(d.caseId)) warn(`ratings/${doc.id}: caseId "${d.caseId}" not found`);
    if (!lawyerIds.has(d.lawyerId)) warn(`ratings/${doc.id}: lawyerId "${d.lawyerId}" not found`);
  }

  // ---- calendar_events -------------------------------------------------------
  for (const doc of calSnap.docs) {
    const d = doc.data();
    if (!lawyerIds.has(d.lawyerId)) warn(`calendar_events/${doc.id}: lawyerId "${d.lawyerId}" not found`);
  }

  console.log('\n============================================================');
  console.log('CASE STATUS BREAKDOWN');
  console.log('============================================================');
  for (const status of VALID_STATUSES) {
    console.log(`  ${status}: ${statusCounts[status] || 0}`);
  }

  console.log('\n============================================================');
  console.log('DERIVED STATISTICS (sanity — same math the app uses)');
  console.log('============================================================');
  console.log(`  Total chat messages:        ${totalMessages}`);
  console.log(`  Total CRM tasks:            ${totalTasks}`);
  console.log(`  Total paid (completed) sum: ${paidTotal.toLocaleString('uz-UZ')} so'm`);

  console.log('\n============================================================');
  if (errors.length === 0) {
    console.log('VALIDATION: PASSED — 0 issues found.');
  } else {
    console.log(`VALIDATION: FAILED — ${errors.length} issue(s) found:`);
    for (const e of errors) console.log(`  - ${e}`);
  }
  console.log('============================================================');

  if (errors.length > 0) process.exitCode = 1;
}

main().catch((error) => {
  console.error('\nVerification crashed:', error);
  process.exit(1);
});
