/**
 * Seeds app_config/beta_update for the Beta Tester Update System.
 *
 * USAGE
 *   node seed_beta_update.js /absolute/path/to/serviceAccountKey.json
 *
 * Flutter never hardcodes tester phones or download URLs — edit this document
 * in Firebase Console (or re-run this script) to target new betas.
 *
 * After Google Play release: set downloadUrl to the Play Store listing URL.
 */

'use strict';

const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = process.argv[2] || process.env.SERVICE_ACCOUNT_PATH;
if (!serviceAccountPath) {
  console.error('Usage: node seed_beta_update.js /path/to/serviceAccountKey.json');
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.resolve(serviceAccountPath))),
});

const db = admin.firestore();

async function main() {
  await db.collection('app_config').doc('beta_update').set(
    {
      enabled: true,
      latestVersion: '1.0.8',
      minimumSupportedVersion: '1.0.5',
      updateRequired: true,
      message:
        'Ilovaning yangi beta versiyasi mavjud. Davom etish uchun ilovani yangilang.',
      // Replace with a real APK (or later Play Store) URL in Console.
      downloadUrl: '',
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
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  console.log('✓ app_config/beta_update written (enabled=true, updateRequired=true)');
  console.log('  Set downloadUrl in Firebase Console before distributing the APK.');
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
