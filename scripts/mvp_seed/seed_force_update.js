/**
 * Completes app_config/force_update for production / tester updates.
 *
 * USAGE
 *   node seed_force_update.js /absolute/path/to/serviceAccountKey.json
 *
 * Replace downloadUrl with a real APK (or Play Store) URL in Console.
 */

'use strict';

const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = process.argv[2] || process.env.SERVICE_ACCOUNT_PATH;
if (!serviceAccountPath) {
  console.error('Usage: node seed_force_update.js /path/to/serviceAccountKey.json');
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.resolve(serviceAccountPath))),
});

const db = admin.firestore();

async function main() {
  const payload = {
    enabled: true,
    allowedPhones: [
      '+998952222222',
      '+998948040800',
      '+998951111111',
      '+998907456266',
      '+998953333333',
      '+998998786555',
      '+998883021700',
      '+998996646300',
      '+998914430700',
      '+998993856434',
    ],
    latestVersion: '1.0.1',
    minimumSupportedVersion: '1.0.0',
    updateRequired: false,
    downloadUrl: '',
    updateMessage:
      'Ilovaning yangi versiyasi mavjud. Davom etish uchun ilovani yangilang.',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await db.collection('app_config').doc('force_update').set(payload, { merge: true });

  const snap = await db.collection('app_config').doc('force_update').get();
  const data = snap.data() || {};
  const required = [
    'enabled',
    'allowedPhones',
    'latestVersion',
    'minimumSupportedVersion',
    'updateRequired',
    'downloadUrl',
    'updateMessage',
  ];
  const missing = required.filter((key) => data[key] === undefined);
  if (missing.length) {
    console.error('✗ Missing fields after write:', missing.join(', '));
    process.exit(1);
  }

  console.log('✓ app_config/force_update complete');
  console.log(JSON.stringify({
    enabled: data.enabled,
    allowedPhones: data.allowedPhones,
    latestVersion: data.latestVersion,
    minimumSupportedVersion: data.minimumSupportedVersion,
    updateRequired: data.updateRequired,
    downloadUrl: data.downloadUrl,
    updateMessage: data.updateMessage,
  }, null, 2));
  console.log('  Set downloadUrl in Firebase Console to the APK (or Play) URL.');
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
