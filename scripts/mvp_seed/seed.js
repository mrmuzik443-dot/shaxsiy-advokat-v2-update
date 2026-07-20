/**
 * Shaxsiy Advokat v2 — MVP demo data seeder
 * ============================================================================
 * Populates the EXISTING production Firestore schema (project
 * "shaxsiy-advokat-v2") with realistic multi-week demo data using the
 * Firebase Admin SDK. This script does NOT change any collection names,
 * document shapes, or business rules — every field written here mirrors
 * exactly what the Flutter app itself writes (see the file-by-file schema
 * references in comments below each writer function).
 *
 * WHAT IT CREATES
 *  - Firebase Auth users for 4 lawyers + 6 clients (real phone-number
 *    accounts, so they can be used to log in later through the normal OTP
 *    flow).
 *  - `lawyers/{uid}`   — full lawyer profiles (services, regions, docs, ...)
 *  - `users/{uid}`     — client profiles
 *  - `legal_requests/{id}` — 25 cases spanning every status the app supports
 *  - `conversations/{caseId}` + `.../messages` — realistic chat threads
 *  - `legal_requests/{id}/tasks` — lawyer CRM tasks
 *  - `payments/{id}` — append-only payment ledger entries
 *  - `notifications/{id}` — unified notification center entries
 *  - `ratings/{id}` — completed-case reviews (also updates lawyer rating)
 *  - `calendar_events/{id}` — a lawyer's "Bugungi rejalar" agenda
 *  - `_counters/caseNumber` — case-number sequence, left consistent with the
 *    number of accepted/completed cases created.
 *
 * USAGE
 *   cd scripts/mvp_seed
 *   npm install
 *   node seed.js /absolute/path/to/serviceAccountKey.json
 *
 * The service account needs the "Firebase Authentication Admin" and
 * "Cloud Datastore User" (or Firestore Admin) IAM roles on the
 * shaxsiy-advokat-v2 project. Generate one from:
 *   Firebase Console → Project settings → Service accounts → Generate new
 *   private key.
 *
 * The script is safe to re-run: cases/messages/tasks/payments/notifications/
 * ratings/calendar events use fixed deterministic IDs (`mvp_...`) so re-runs
 * overwrite the same demo docs instead of duplicating them. Lawyer/client
 * Auth accounts are looked up by phone number before creating new ones.
 * ============================================================================
 */

'use strict';

const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = process.argv[2] || process.env.SERVICE_ACCOUNT_PATH;
if (!serviceAccountPath) {
  console.error(
    'Usage: node seed.js /absolute/path/to/serviceAccountKey.json\n' +
      '   or: set SERVICE_ACCOUNT_PATH env var to the key file path.',
  );
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.resolve(serviceAccountPath))),
});

const auth = admin.auth();
const db = admin.firestore();
const Timestamp = admin.firestore.Timestamp;

// ---------------------------------------------------------------------------
// Small date helpers — all "historical" timestamps are explicit Timestamps
// (not serverTimestamp()) so the data reads like several weeks of real
// usage instead of everything happening "now".
// ---------------------------------------------------------------------------
const NOW = new Date();
function daysAgo(n, hour = 10, minute = 0) {
  const d = new Date(NOW);
  d.setDate(d.getDate() - n);
  d.setHours(hour, minute, 0, 0);
  return d;
}
function plusMinutes(date, n) {
  return new Date(date.getTime() + n * 60000);
}
function ts(date) {
  return Timestamp.fromDate(date);
}

// ---------------------------------------------------------------------------
// Constants mirrored 1:1 from the Dart source (see comments) — NOT redefined
// architecture, just copied literal values so the seeded docs are readable
// by the exact same app code.
// ---------------------------------------------------------------------------
const UserRoles = { client: 'Mijoz', lawyer: 'Advokat' }; // core/constants/user_roles.dart
const LawyerStatus = { pending: 'pending', approved: 'approved', rejected: 'rejected' }; // lawyers/data/lawyer_status.dart
const LegalRequestStatus = {
  pending: 'pending',
  waitingForOffers: 'waiting_for_offers',
  accepted: 'accepted',
  rejected: 'rejected',
  lawyerRejected: 'lawyer_rejected',
}; // legal_request/domain/entities/legal_request_status.dart
const CaseStatus = {
  waitingForOffers: 'waiting_for_offers',
  waitingLawyer: 'pending',
  lawyerRejected: 'lawyer_rejected',
  active: 'active',
  completed: 'completed',
  cancelled: 'cancelled',
}; // cabinet/data/constants/case_status.dart — English technical values
// Legacy demo docs may still have Uzbek "Bekor qilingan"; the Flutter
// CaseStatus.normalize() maps that on read.
const LegalRequestTypes = { public: 'public', direct: 'direct' }; // legal_request_type.dart
const PaymentStatus = {
  pending: 'pending',
  requested: 'requested',
  paid: 'paid',
}; // payment/data/constants/payment_status.dart
const NotificationRoles = { client: 'client', lawyer: 'lawyer' }; // notification_types.dart
const NotificationTargets = {
  caseWorkspace: 'case_workspace',
  chat: 'chat',
  payment: 'payment',
  rating: 'rating',
}; // notification_types.dart
const NotificationTypes = {
  requestAccepted: 'requestAccepted',
  requestRejected: 'requestRejected',
  newMessage: 'newMessage',
  paymentRequested: 'paymentRequested',
  paymentCompleted: 'paymentCompleted',
  caseCompleted: 'caseCompleted',
  directLegalRequest: 'directLegalRequest',
}; // notification_types.dart
const ChatSenderRoles = { client: 'client', lawyer: 'lawyer' }; // chat_constants.dart
const CaseTaskPriority = { low: 'low', medium: 'medium', high: 'high' };
const CaseTaskStatus = { todo: 'todo', inProgress: 'in_progress', done: 'done' };

function caseNumberFor(sequence) {
  return `CASE-${String(sequence).padStart(6, '0')}`;
}

let idCounter = 0;
function newId(prefix) {
  idCounter += 1;
  return `${prefix}${String(idCounter).padStart(4, '0')}`;
}

// ---------------------------------------------------------------------------
// 1. Auth users — 4 lawyers + 6 clients, real phone numbers, real Firebase
//    Auth accounts (loggable in later through the normal OTP flow).
// ---------------------------------------------------------------------------
const LAWYER_SEED = [
  {
    key: 'lawyer1',
    phone: '+998948040800',
    firstName: 'Sardor',
    lastName: 'Yusupov',
    specializations: ['Fuqarolik', 'Korporativ'],
    categories: ['Fuqarolik huquqi', 'Biznes huquqi', 'Iqtisodiy sud'],
    region: 'Toshkent shahri',
    district: 'Chilonzor',
    regions: ['Toshkent shahri', 'Toshkent viloyati'],
    districts: ['Chilonzor', 'Mirzo Ulug\'bek'],
    experience: 11,
    licenseNumber: 'AA-0451213',
    education: 'TDYU, Xalqaro huquq fakulteti',
    about:
      'Fuqarolik va biznes huquqi bo\'yicha 11 yillik tajribaga ega advokat. ' +
      'Shartnomalar, tijorat nizolari va kompaniya tashkil etish masalalarida ixtisoslashgan.',
    meetingType: 'both',
    status: LawyerStatus.approved,
    isVerified: true,
    rating: 4.8,
    reviewCount: 0, // filled by ratings loop
    completedCases: 0, // filled by cases loop
  },
  {
    key: 'lawyer2',
    phone: '+998907456266',
    firstName: 'Nodira',
    lastName: 'Karimova',
    specializations: ['Oila'],
    categories: ['Oila huquqi', 'Meros huquqi'],
    region: 'Samarqand',
    district: 'Samarqand shahri',
    regions: ['Samarqand', 'Buxoro'],
    districts: ['Samarqand shahri', 'Buxoro shahri'],
    experience: 8,
    licenseNumber: 'AA-0398271',
    education: 'Samarqand davlat universiteti, Huquqshunoslik',
    about:
      'Oilaviy nizolar, ajralish, farzand taqsimoti va meros ishlari bo\'yicha ' +
      'mijozlarga xayrixoh va samarali yordam ko\'rsataman.',
    meetingType: 'online',
    status: LawyerStatus.approved,
    isVerified: true,
    rating: 4.6,
    reviewCount: 0,
    completedCases: 0,
  },
  {
    key: 'lawyer3',
    phone: '+998996646300',
    firstName: 'Aziz',
    lastName: 'Rahimov',
    specializations: ['Jinoyat', "Ma'muriy"],
    categories: ['Jinoyat huquqi', "Ma'muriy huquq"],
    region: 'Buxoro',
    district: 'Buxoro shahri',
    regions: ['Buxoro'],
    districts: ['Buxoro shahri'],
    experience: 5,
    licenseNumber: 'AA-0432987',
    education: 'Buxoro davlat universiteti, Huquqshunoslik',
    about:
      'Jinoyat va ma\'muriy huquq bo\'yicha 5 yillik tajribaga ega advokat. ' +
      'Himoya, ayblov va ma\'muriy nizolar bo\'yicha ishlaydi.',
    meetingType: 'both',
    status: LawyerStatus.approved,
    isVerified: true,
    rating: 4.7,
    reviewCount: 0,
    completedCases: 0,
  },
  {
    key: 'lawyer4',
    phone: '+998914430700',
    firstName: 'Dilnoza',
    lastName: 'Tashkentova',
    specializations: ['Mehnat', 'Soliq'],
    categories: ['Mehnat huquqi', 'Soliq huquqi', 'Yer huquqi'],
    region: 'Toshkent viloyati',
    district: 'Toshkent tumani',
    regions: ['Toshkent viloyati', 'Toshkent shahri'],
    districts: ['Toshkent tumani', 'Qibray'],
    experience: 6,
    licenseNumber: 'AA-0417650',
    education: 'O\'zbekiston davlat huquq universiteti',
    about:
      'Mehnat nizolari, soliq maslahati va yer-mulk masalalari bo\'yicha ' +
      'ixtisoslashgan advokat.',
    meetingType: 'offline',
    status: LawyerStatus.approved,
    isVerified: true,
    rating: 4.9,
    reviewCount: 0,
    completedCases: 0,
  },
];

const CLIENT_SEED = [
  { key: 'client1', phone: '+998951111111', firstName: 'Bekzod', lastName: 'Aliyev' },
  { key: 'client2', phone: '+998952222222', firstName: 'Malika', lastName: 'Yusupova' },
  { key: 'client3', phone: '+998953333333', firstName: 'Farrux', lastName: 'Nazarov' },
  { key: 'client4', phone: '+998954444444', firstName: 'Gulnora', lastName: 'Ergasheva' },
  { key: 'client5', phone: '+998955555555', firstName: 'Jasur', lastName: 'Toshmatov' },
  { key: 'client6', phone: '+998883021700', firstName: 'Shahnoza', lastName: 'Qodirova' },
];

/** Strips the country code the same way PhoneFormatter.normalize() does. */
function normalizePhone(e164) {
  const digits = e164.replace(/\D/g, '');
  return digits.startsWith('998') && digits.length === 12 ? digits.slice(3) : digits;
}

async function getOrCreateAuthUser(phone, displayName) {
  try {
    const existing = await auth.getUserByPhoneNumber(phone);
    return existing.uid;
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }
  const created = await auth.createUser({ phoneNumber: phone, displayName });
  return created.uid;
}

// ---------------------------------------------------------------------------
// 2. Lawyer profile builder — mirrors LawyerFirestoreMapper +
//    LawyerMyProfilePage._save() payload shape exactly.
//    (lib/features/lawyers/data/lawyer_firestore_mapper.dart,
//     lib/features/lawyers/presentation/pages/lawyer_my_profile_page.dart)
// ---------------------------------------------------------------------------
function buildServiceList(seed) {
  const now = daysAgo(40);
  const base = [
    {
      serviceId: 'consult',
      title: 'Huquqiy maslahat',
      description: 'Onlayn / telefon orqali dastlabki maslahat',
      price: 0,
      priceType: 'free',
      duration: '20 daqiqa',
    },
    {
      serviceId: 'video',
      title: 'Video maslahat',
      description: 'Video qo\'ng\'iroq orqali batafsil maslahat',
      price: 150000,
      priceType: 'fixed',
      duration: '1 soat',
    },
    {
      serviceId: 'offline',
      title: 'Ofisda qabul',
      description: 'Ofisda shaxsiy uchrashuv',
      price: 250000,
      priceType: 'fixed',
      duration: '1 soat',
    },
    {
      serviceId: 'documents',
      title: 'Hujjat tayyorlash',
      description: 'Shartnoma, ariza, da\'vo arizasi va boshqalar',
      price: 300000,
      priceType: 'from',
      duration: '2-3 kun',
    },
    {
      serviceId: 'court',
      title: 'Sudda vakillik qilish',
      description: 'Birinchi instansiya sudlarida vakillik',
      price: 1500000,
      priceType: 'from',
      duration: 'Ish davomida',
    },
  ];
  return base.map((service, index) => ({
    serviceId: service.serviceId,
    title: service.title,
    description: service.description,
    price: service.price,
    priceType: service.priceType,
    duration: service.duration,
    enabled: true,
    sortOrder: index,
    createdAt: ts(now),
    updatedAt: ts(now),
  }));
}

function buildWorkingHours() {
  const weekday = { enabled: true, start: '09:00', end: '18:00' };
  const weekend = { enabled: false, start: '09:00', end: '18:00' };
  return {
    monday: weekday,
    tuesday: weekday,
    wednesday: weekday,
    thursday: weekday,
    friday: weekday,
    saturday: weekend,
    sunday: weekend,
  };
}

function buildLawyerDocuments(seed, createdAt) {
  if (seed.incompleteProfile) return [];
  return [
    {
      id: newId('doc'),
      title: 'Advokatlik guvohnomasi',
      type: 'pdf',
      storagePath: '',
      downloadUrl: 'https://picsum.photos/seed/license-' + seed.key + '/600/800',
      uploadedAt: ts(createdAt),
      verified: true,
    },
  ];
}

async function seedLawyer(seed, index) {
  const uid = await getOrCreateAuthUser(seed.phone, `${seed.firstName} ${seed.lastName}`);
  const createdAt = daysAgo(45 - index * 2);
  const serviceList = buildServiceList(seed);
  const documents = buildLawyerDocuments(seed, createdAt);

  const data = {
    uid,
    role: UserRoles.lawyer,
    status: seed.status,
    isVerified: seed.isVerified,
    firstName: seed.firstName,
    lastName: seed.lastName,
    fatherName: '',
    gender: '',
    birthDate: null,
    phone: normalizePhone(seed.phone),
    email: `${seed.firstName.toLowerCase()}.${seed.lastName.toLowerCase()}@shaxsiyadvokat.uz`,
    avatarUrl: `https://i.pravatar.cc/300?u=${seed.key}`,
    licenseNumber: seed.licenseNumber,
    licenseIssueDate: seed.licenseNumber ? ts(daysAgo(365 * 3)) : null,
    experience: seed.experience,
    workType: 'individual',
    lawFirmName: '',
    specializations: seed.specializations,
    languages: seed.incompleteProfile ? [] : ['O\'zbek', 'Rus'],
    office: {
      region: seed.region,
      district: seed.district,
      address: seed.incompleteProfile ? '' : `${seed.district}, Advokatlar ko'chasi 12`,
    },
    serviceArea: {
      nationwide: false,
      online: seed.meetingType !== 'offline',
      regions: seed.regions,
    },
    services: {
      video: { enabled: true, firstConsultationFree: false, freeMinutes: 0, price: 150000, billingMethod: 'Soatiga' },
      phone: { enabled: false, firstConsultationFree: false, freeMinutes: 0, price: 0, billingMethod: 'Soatiga' },
      chat: { enabled: true, firstConsultationFree: true, freeMinutes: 20, price: 0, billingMethod: 'Soatiga' },
      offline: { enabled: true, firstConsultationFree: false, freeMinutes: 0, price: 250000, billingMethod: 'Soatiga' },
      documents: { enabled: true, firstConsultationFree: false, freeMinutes: 0, price: 300000, billingMethod: 'Fiksirlangan' },
      court: { enabled: true, firstConsultationFree: false, freeMinutes: 0, price: 1500000, billingMethod: 'Fiksirlangan' },
    },
    workingHours: seed.incompleteProfile ? {} : buildWorkingHours(),
    about: seed.about,
    rating: seed.rating,
    averageRating: seed.rating,
    reviewCount: 0,
    completedCases: 0,
    responseTime: 15,
    profileViews: 30 + index * 17,
    regions: seed.incompleteProfile ? [] : seed.regions,
    districts: seed.incompleteProfile ? [] : seed.districts,
    serviceList: seed.incompleteProfile ? [] : serviceList,
    documents,
    education: seed.education,
    membership: '',
    meetingType: seed.meetingType,
    position: 'Advokat',
    createdAt: ts(createdAt),
    updatedAt: ts(daysAgo(1)),
    lastLogin: ts(daysAgo(0, 9, 15)),
  };

  // profileCompletion mirrors LawyerMyProfilePage._computeProfileCompletion():
  // 8 checks (phone verified, role selected, name, license, region+district,
  // specialization, paid service, + "Tasdiqlash" bonus once ALL are done).
  const checks = [
    true,
    true,
    Boolean(seed.firstName && seed.lastName),
    Boolean(seed.licenseNumber),
    !seed.incompleteProfile,
    seed.specializations.length > 0,
    !seed.incompleteProfile,
  ];
  const allDone = checks.every(Boolean);
  const completed = checks.filter(Boolean).length + (allDone ? 1 : 0);
  data.profileCompletion = Math.round((completed / (checks.length + 1)) * 100);
  data.profileCompleted = data.profileCompletion >= 100;

  await db.collection('lawyers').doc(uid).set(data, { merge: false });
  return { ...seed, uid, index };
}

// ---------------------------------------------------------------------------
// 3. Client profile builder — mirrors FirestoreUserRepository.createOrUpdateClient
//    (lib/features/auth/data/firestore_user_repository.dart)
// ---------------------------------------------------------------------------
async function seedClient(seed, index) {
  const uid = await getOrCreateAuthUser(seed.phone, `${seed.firstName} ${seed.lastName}`);
  const createdAt = daysAgo(50 - index * 3);

  await db.collection('users').doc(uid).set(
    {
      firstName: seed.firstName,
      lastName: seed.lastName,
      phone: normalizePhone(seed.phone),
      role: UserRoles.client,
      isVerified: true,
      status: 'active',
      photoUrl: `https://i.pravatar.cc/300?u=${seed.key}`,
      language: 'uz',
      authUids: [uid],
      createdAt: ts(createdAt),
      updatedAt: ts(daysAgo(1)),
      lastLogin: ts(daysAgo(0, 18, 40)),
    },
    { merge: false },
  );

  return { ...seed, uid, index };
}

// ---------------------------------------------------------------------------
// 4. Case scenarios — 25 cases spanning every status the Cabinet supports.
//    Fields mirror CreateLegalRequest.toFirestore() +
//    AcceptLegalRequestCaseService.acceptAndCreateCase() +
//    firestore_chat_repository.dart's denormalized summary fields.
// ---------------------------------------------------------------------------
const CATEGORIES = [
  'Fuqarolik huquqi',
  'Biznes huquqi',
  'Mehnat huquqi',
  "Ma'muriy huquq",
  'Oila huquqi',
  'Soliq huquqi',
  'Jinoyat huquqi',
  'Meros huquqi',
  'Yer huquqi',
  'Intellektual mulk',
];

const CASE_TITLES = {
  'Fuqarolik huquqi': ['Ijara shartnomasi bo\'yicha nizo', 'Ko\'chmas mulk oldi-sotdi bitimi', 'Qarz shartnomasi bo\'yicha da\'vo'],
  'Biznes huquqi': ['MChJ tashkil etish bo\'yicha maslahat', 'Ta\'minot shartnomasi ustidan nizo', 'Investor bilan shartnoma tuzish'],
  'Mehnat huquqi': ['Ishdan noqonuniy bo\'shatish', 'Mehnat haqi to\'lanmaganligi bo\'yicha da\'vo', 'Mehnat shartnomasini bekor qilish'],
  "Ma'muriy huquq": ['Ma\'muriy jarima ustidan shikoyat', 'Litsenziya rad etilishi bo\'yicha ariza'],
  'Oila huquqi': ['Er-xotinni ajratish jarayoni', 'Farzand vasiyligi bo\'yicha nizo', 'Alimentlarni undirish'],
  'Soliq huquqi': ['Soliq tekshiruvi natijalariga shikoyat', 'QQS qaytarilishi bo\'yicha murojaat'],
  'Jinoyat huquqi': ['Himoyachi sifatida ishtirok etish', 'Jinoyat ishi bo\'yicha maslahat'],
  'Meros huquqi': ['Meros taqsimoti bo\'yicha nizo', 'Vasiyatnomani tasdiqlash'],
  'Yer huquqi': ['Yer uchastkasi chegarasi bo\'yicha nizo', 'Qishloq xo\'jaligi yerini rasmiylashtirish'],
  'Intellektual mulk': ['Savdo belgisini ro\'yxatdan o\'tkazish', 'Mualliflik huquqi buzilishi bo\'yicha da\'vo'],
};

let categoryTitleCursor = {};
function nextTitle(category) {
  const list = CASE_TITLES[category];
  const cursor = categoryTitleCursor[category] || 0;
  categoryTitleCursor[category] = cursor + 1;
  return list[cursor % list.length];
}

/**
 * Each entry fully describes one demo case. `status` drives which
 * lifecycle branch is written; `chat`, `tasks`, `payment` describe which
 * sub-scenario to generate (or `null` to skip entirely).
 */
function buildCasePlan(lawyers, clients) {
  const L = (i) => lawyers[i];
  const C = (i) => clients[i];

  return [
    // ---- 1) Waiting for lawyer (public marketplace, no lawyer yet) -------
    { category: 'Fuqarolik huquqi', client: C(0), status: 'waiting_for_offers', createdDaysAgo: 2, budget: 800000 },
    { category: 'Biznes huquqi', client: C(2), status: 'waiting_for_offers', createdDaysAgo: 1, budget: 2500000 },
    { category: 'Yer huquqi', client: C(4), status: 'waiting_for_offers', createdDaysAgo: 4, budget: 1200000 },

    // ---- 2) Lawyer invited (private request, awaiting accept) -----------
    { category: 'Mehnat huquqi', client: C(1), status: 'pending', targetLawyer: L(3), createdDaysAgo: 3 },
    { category: 'Oila huquqi', client: C(3), status: 'pending', targetLawyer: L(1), createdDaysAgo: 2 },
    { category: 'Jinoyat huquqi', client: C(5), status: 'pending', targetLawyer: L(2), createdDaysAgo: 1 },

    // ---- 3) Lawyer rejected (case retained, awaiting new lawyer pick) ---
    { category: 'Ma\'muriy huquq', client: C(2), status: 'lawyer_rejected', rejectedBy: L(2), createdDaysAgo: 6 },
    { category: 'Meros huquqi', client: C(4), status: 'lawyer_rejected', rejectedBy: L(1), createdDaysAgo: 5 },

    // ---- 4) Active — accepted, chat ongoing, payment pending ------------
    { category: 'Fuqarolik huquqi', client: C(1), lawyer: L(0), status: 'active', createdDaysAgo: 14, acceptedDaysAgo: 13, chat: 'long', tasks: 'several', payment: 'none' },
    { category: 'Soliq huquqi', client: C(3), lawyer: L(3), status: 'active', createdDaysAgo: 10, acceptedDaysAgo: 9, chat: 'short', tasks: 'none', payment: 'none' },
    { category: 'Oila huquqi', client: C(0), lawyer: L(1), status: 'active', createdDaysAgo: 8, acceptedDaysAgo: 7, chat: 'first_only', tasks: 'one', payment: 'none' },

    // ---- 5) Active — payment requested / partially paid ------------------
    { category: 'Biznes huquqi', client: C(5), lawyer: L(0), status: 'active', createdDaysAgo: 20, acceptedDaysAgo: 19, chat: 'long', tasks: 'several', payment: 'requested', amount: 3000000 },
    { category: 'Yer huquqi', client: C(2), lawyer: L(3), status: 'active', createdDaysAgo: 18, acceptedDaysAgo: 17, chat: 'medium', tasks: 'one', payment: 'partial', amount: 1800000, paid: 700000 },
    { category: 'Mehnat huquqi', client: C(4), lawyer: L(3), status: 'active', createdDaysAgo: 16, acceptedDaysAgo: 15, chat: 'medium', tasks: 'none', payment: 'partial', amount: 2200000, paid: 1000000 },

    // ---- 6) Active — fully paid, ready to complete ------------------------
    { category: 'Jinoyat huquqi', client: C(1), lawyer: L(2), status: 'active', createdDaysAgo: 25, acceptedDaysAgo: 24, chat: 'long', tasks: 'several', payment: 'paid', amount: 4000000, paid: 4000000, voice: true },
    { category: 'Intellektual mulk', client: C(3), lawyer: L(0), status: 'active', createdDaysAgo: 22, acceptedDaysAgo: 21, chat: 'medium', tasks: 'one', payment: 'paid', amount: 1500000, paid: 1500000 },

    // ---- 7) Completed (with/without rating) --------------------------------
    { category: 'Fuqarolik huquqi', client: C(2), lawyer: L(0), status: 'completed', createdDaysAgo: 40, acceptedDaysAgo: 39, completedDaysAgo: 25, chat: 'long', tasks: 'several', payment: 'paid', amount: 2000000, paid: 2000000, rating: 5, image: true },
    { category: 'Oila huquqi', client: C(0), lawyer: L(1), status: 'completed', createdDaysAgo: 38, acceptedDaysAgo: 37, completedDaysAgo: 20, chat: 'medium', tasks: 'several', payment: 'paid', amount: 900000, paid: 900000, rating: 5 },
    { category: 'Meros huquqi', client: C(4), lawyer: L(1), status: 'completed', createdDaysAgo: 35, acceptedDaysAgo: 34, completedDaysAgo: 18, chat: 'short', tasks: 'one', payment: 'paid', amount: 1200000, paid: 1200000, rating: 4 },
    { category: 'Biznes huquqi', client: C(5), lawyer: L(0), status: 'completed', createdDaysAgo: 33, acceptedDaysAgo: 32, completedDaysAgo: 12, chat: 'long', tasks: 'several', payment: 'paid', amount: 5000000, paid: 5000000, rating: 5 },
    { category: 'Mehnat huquqi', client: C(3), lawyer: L(3), status: 'completed', createdDaysAgo: 30, acceptedDaysAgo: 29, completedDaysAgo: 10, chat: 'medium', tasks: 'one', payment: 'paid', amount: 1600000, paid: 1600000 }, // no rating
    { category: 'Soliq huquqi', client: C(1), lawyer: L(3), status: 'completed', createdDaysAgo: 28, acceptedDaysAgo: 27, completedDaysAgo: 8, chat: 'short', tasks: 'none', payment: 'paid', amount: 800000, paid: 800000 }, // no rating
    { category: 'Ma\'muriy huquq', client: C(2), lawyer: L(2), status: 'completed', createdDaysAgo: 26, acceptedDaysAgo: 25, completedDaysAgo: 5, chat: 'medium', tasks: 'several', payment: 'paid', amount: 700000, paid: 700000, rating: 4 },

    // ---- 8) Cancelled -------------------------------------------------------
    { category: 'Yer huquqi', client: C(5), lawyer: L(3), status: 'cancelled', createdDaysAgo: 15, acceptedDaysAgo: 14, cancelledDaysAgo: 9, chat: 'first_only', tasks: 'none', payment: 'none' },
    { category: 'Jinoyat huquqi', client: C(0), lawyer: L(2), status: 'cancelled', createdDaysAgo: 12, acceptedDaysAgo: 11, cancelledDaysAgo: 6, chat: 'short', tasks: 'none', payment: 'requested', amount: 1000000 },
  ];
}

// ---------------------------------------------------------------------------
// 5. Chat scenario writers (conversations/{caseId} + .../messages)
//    (lib/features/chat/data/repositories/firestore_chat_repository.dart)
// ---------------------------------------------------------------------------
const CHAT_SCRIPTS = {
  first_only: (client, lawyer) => [
    { from: 'lawyer', text: `Assalomu alaykum, ${client.firstName}! Men ${lawyer.firstName} ${lawyer.lastName}, sizning ishingizni qabul qildim. Tafsilotlarni muhokama qilaylik.` },
  ],
  short: (client, lawyer) => [
    { from: 'lawyer', text: `Assalomu alaykum, ${client.firstName}! Ishingizni ko'rib chiqdim, bir nechta savolim bor.` },
    { from: 'client', text: 'Assalomu alaykum, albatta, so\'rang.' },
    { from: 'lawyer', text: 'Hujjatlarning asl nusxasi sizda bormi? Keyingi qadamni shu asosda belgilaymiz.' },
  ],
  medium: (client, lawyer) => [
    { from: 'lawyer', text: `Assalomu alaykum, ${client.firstName}! Ishingiz bo'yicha ishni boshladim.` },
    { from: 'client', text: 'Assalomu alaykum, rahmat! Qancha vaqt talab qilinadi?' },
    { from: 'lawyer', text: 'Taxminan 1-2 hafta, hujjatlar to\'liq bo\'lsa tezroq bo\'ladi.' },
    { from: 'client', text: 'Tushunarli, hujjatlarni yuboraman.' },
    { from: 'lawyer', text: 'Zo\'r, kutib qolaman. Savol bo\'lsa yozing.' },
  ],
  long: (client, lawyer) => [
    { from: 'lawyer', text: `Assalomu alaykum, ${client.firstName}! Ishingizni qabul qildim, keling batafsil gaplashamiz.` },
    { from: 'client', text: 'Assalomu alaykum! Rahmat qabul qilganingiz uchun.' },
    { from: 'lawyer', text: 'Avvalo, vaziyat bo\'yicha barcha hujjatlarni ko\'rib chiqishim kerak.' },
    { from: 'client', text: 'Albatta, hozir yuboraman.' },
    { from: 'lawyer', text: 'Rahmat, oldim. Bir necha kun ichida tahlil qilib, strategiyani taqdim etaman.' },
    { from: 'client', text: 'Zo\'r, minnatdorman.' },
    { from: 'lawyer', text: 'Tahlil qildim — vaziyat ijobiy, lekin qo\'shimcha dalil kerak bo\'ladi.' },
    { from: 'client', text: 'Qanday dalil kerak bo\'ladi?' },
    { from: 'lawyer', text: 'Guvohlar ma\'lumoti va yozishmalar bo\'lsa juda foydali bo\'lardi.' },
    { from: 'client', text: 'Tayyorlab beraman, ertaga yuboraman.' },
    { from: 'lawyer', text: 'Ajoyib, minnatdorman. Jarayon haqida doim xabardor qilib boraman.' },
  ],
};

async function seedChatForCase(caseId, client, lawyer, plan) {
  if (!plan.chat) return { lastMessage: '', lastMessageAt: null, lastSenderId: null, lastSenderRole: null, unreadClient: 0, unreadLawyer: 0 };

  const script = [...CHAT_SCRIPTS[plan.chat](client, lawyer)];
  if (plan.voice) script.push({ from: 'lawyer', text: "\uD83C\uDF99\uFE0F Ovozli xabar — 0:34" });
  if (plan.image) script.push({ from: 'client', text: "\uD83D\uDCF7 Rasm yuborildi" });

  const convRef = db.collection('conversations').doc(caseId);
  const baseTime = daysAgo(plan.acceptedDaysAgo ?? plan.createdDaysAgo, 11, 0);

  await convRef.set({
    caseId,
    clientId: client.uid,
    lawyerId: lawyer.uid,
    lastMessage: '',
    lastMessageAt: ts(baseTime),
    lastSenderId: null,
    createdAt: ts(baseTime),
    updatedAt: ts(baseTime),
  });

  let unreadClient = 0;
  let unreadLawyer = 0;
  let last = null;

  for (let i = 0; i < script.length; i += 1) {
    const entry = script[i];
    const senderIsLawyer = entry.from === 'lawyer';
    const senderId = senderIsLawyer ? lawyer.uid : client.uid;
    const senderRole = senderIsLawyer ? ChatSenderRoles.lawyer : ChatSenderRoles.client;
    const messageTime = plusMinutes(baseTime, i * 37);
    const isLastMessage = i === script.length - 1;
    // Everything except the very last message is marked read by both sides so
    // only the newest message shows up as "unread" (matches real usage).
    const readBy = isLastMessage ? [senderId] : [client.uid, lawyer.uid];

    await convRef.collection('messages').doc(`msg${String(i + 1).padStart(2, '0')}`).set({
      id: `msg${String(i + 1).padStart(2, '0')}`,
      senderId,
      senderRole,
      text: entry.text,
      attachments: [],
      createdAt: ts(messageTime),
      readBy,
      type: 'text',
    });

    if (isLastMessage && !senderIsLawyer) unreadLawyer = 1;
    if (isLastMessage && senderIsLawyer) unreadClient = 1;
    last = { text: entry.text, time: messageTime, senderId, senderRole };
  }

  await convRef.update({
    lastMessage: last.text,
    lastMessageAt: ts(last.time),
    lastSenderId: last.senderId,
    updatedAt: ts(last.time),
  });

  return {
    lastMessage: last.text,
    lastMessageAt: last.time,
    lastSenderId: last.senderId,
    lastSenderRole: last.senderRole,
    unreadClient,
    unreadLawyer,
  };
}

// ---------------------------------------------------------------------------
// 6. Task scenario writers (legal_requests/{caseId}/tasks)
//    (lib/features/case/data/models/case_task.dart)
// ---------------------------------------------------------------------------
const TASK_LIBRARY = [
  { title: 'Mijozdan hujjatlarni so\'rash', priority: CaseTaskPriority.medium },
  { title: 'Sud uchun arizani tayyorlash', priority: CaseTaskPriority.high },
  { title: 'Qarshi tomon bilan muzokara', priority: CaseTaskPriority.medium },
  { title: 'Guvohlar ma\'lumotini yig\'ish', priority: CaseTaskPriority.low },
  { title: 'Shartnoma loyihasini tayyorlash', priority: CaseTaskPriority.high },
];

async function seedTasksForCase(caseId, lawyerUid, plan) {
  if (!plan.tasks || plan.tasks === 'none') return 0;
  const count = plan.tasks === 'one' ? 1 : 3;
  const baseTime = daysAgo(plan.acceptedDaysAgo ?? plan.createdDaysAgo, 12, 0);

  for (let i = 0; i < count; i += 1) {
    const template = TASK_LIBRARY[i % TASK_LIBRARY.length];
    const createdAt = plusMinutes(baseTime, i * 180);
    // First tasks in a "several" batch are done, last one stays open — a
    // realistic in-progress CRM board.
    const isDone = plan.tasks === 'several' ? i < count - 1 : plan.status === 'completed';
    const deadline = plusMinutes(createdAt, 60 * 24 * (2 + i));

    await db
      .collection('legal_requests')
      .doc(caseId)
      .collection('tasks')
      .doc(`task${String(i + 1).padStart(2, '0')}`)
      .set({
        id: `task${String(i + 1).padStart(2, '0')}`,
        title: template.title,
        description: '',
        deadline: ts(deadline),
        priority: template.priority,
        status: isDone ? CaseTaskStatus.done : CaseTaskStatus.todo,
        completedAt: isDone ? ts(plusMinutes(createdAt, 60 * 24)) : null,
        createdBy: lawyerUid,
        createdAt: ts(createdAt),
        updatedAt: ts(createdAt),
      });
  }
  return count;
}

// ---------------------------------------------------------------------------
// 7. Payment ledger writers (payments/{id})
//    (lib/features/payment/data/repositories/firestore_case_payment_repository.dart)
// ---------------------------------------------------------------------------
let paymentSeq = 0;
async function seedPaymentsForCase(caseId, caseNumber, client, lawyer, plan) {
  if (!plan.payment || plan.payment === 'none') return;

  const requestedAt = daysAgo(plan.acceptedDaysAgo ?? plan.createdDaysAgo, 15, 0);
  const serviceName = 'Sudda vakillik qilish';
  const serviceId = 'court';

  paymentSeq += 1;
  await db.collection('payments').doc(`mvp_pay_${String(paymentSeq).padStart(3, '0')}`).set({
    id: `mvp_pay_${String(paymentSeq).padStart(3, '0')}`,
    caseId,
    caseNumber,
    clientId: client.uid,
    lawyerId: lawyer.uid,
    amount: plan.amount,
    status: PaymentStatus.pending,
    method: '',
    serviceId,
    serviceName,
    comment: 'Dastlabki to\'lov talabi',
    createdBy: 'lawyer',
    createdAt: ts(requestedAt),
    // CRM/Admin/Analytics-ready fields (case_payment.dart) — additive only,
    // existing `method`/`createdBy`/`createdAt` above are unchanged.
    requestedBy: lawyer.uid,
    requestedAt: ts(requestedAt),
    paidAt: null,
    paymentMethod: '',
    currency: 'UZS',
  });

  if (plan.payment === 'requested') return; // no payment made yet

  const paidAt = plusMinutes(requestedAt, 60 * 24);
  const isFull = plan.payment === 'paid';
  paymentSeq += 1;
  await db.collection('payments').doc(`mvp_pay_${String(paymentSeq).padStart(3, '0')}`).set({
    id: `mvp_pay_${String(paymentSeq).padStart(3, '0')}`,
    caseId,
    caseNumber,
    clientId: client.uid,
    lawyerId: lawyer.uid,
    amount: plan.paid,
    status: isFull ? PaymentStatus.paid : PaymentStatus.requested,
    method: 'Click',
    serviceId,
    serviceName,
    comment: '',
    createdBy: 'client',
    createdAt: ts(paidAt),
    requestedBy: lawyer.uid,
    requestedAt: ts(requestedAt),
    paidAt: ts(paidAt),
    paymentMethod: 'Click',
    currency: 'UZS',
  });
}

// ---------------------------------------------------------------------------
// 8. Notifications (notifications/{id})
//    (lib/features/notifications/data/services/firestore_notification_writer.dart)
// ---------------------------------------------------------------------------
let notifSeq = 0;
async function writeNotification({ userId, role, type, title, body, caseId, targetScreen, createdAt, isRead }) {
  notifSeq += 1;
  const id = `mvp_notif_${String(notifSeq).padStart(3, '0')}`;
  await db.collection('notifications').doc(id).set({
    notificationId: id,
    recipientUid: userId,
    recipientRole: role,
    type,
    title,
    body,
    ...(caseId ? { caseId } : {}),
    targetScreen: targetScreen || '',
    targetArguments: caseId ? { caseId } : {},
    isRead,
    createdAt: ts(createdAt),
    id,
    userId,
    role,
  });
}

// ---------------------------------------------------------------------------
// 9. Ratings (ratings/{id}) + lawyer aggregate update
//    (lib/features/rating/data/repositories/firestore_rating_repository.dart)
// ---------------------------------------------------------------------------
const ratingAccumulator = {}; // lawyerUid -> { sum, count }
async function seedRatingForCase(caseId, client, lawyer, plan) {
  if (!plan.rating) return;
  const createdAt = plusMinutes(daysAgo(plan.completedDaysAgo, 16, 0), 30);
  const id = `mvp_rating_${caseId}`;

  await db.collection('ratings').doc(id).set({
    id,
    caseId,
    lawyerId: lawyer.uid,
    clientId: client.uid,
    stars: plan.rating,
    review:
      plan.rating >= 5
        ? 'Juda professional va tez yordam berdi. Tavsiya qilaman!'
        : 'Yaxshi ishladi, natijadan mamnunman.',
    createdAt: ts(createdAt),
  });

  const acc = ratingAccumulator[lawyer.uid] || { sum: 0, count: 0 };
  acc.sum += plan.rating;
  acc.count += 1;
  ratingAccumulator[lawyer.uid] = acc;
}

// ---------------------------------------------------------------------------
// 10. Calendar events (calendar_events/{id}) — lawyer "Bugungi rejalar"
// ---------------------------------------------------------------------------
async function seedCalendarEvents(lawyers) {
  const today = new Date(NOW);
  today.setHours(0, 0, 0, 0);

  const events = [
    { lawyer: lawyers[0], title: 'Mijoz bilan ofisda uchrashuv', hour: 11, minute: 0, durationMin: 60, type: 'meeting' },
    { lawyer: lawyers[0], title: 'Sud majlisi — Chilonzor tumani sudi', hour: 15, minute: 0, durationMin: 90, type: 'court' },
    { lawyer: lawyers[3], title: 'Video maslahat — mehnat nizosi', hour: 10, minute: 30, durationMin: 45, type: 'video_call' },
    // lawyers[1] and lawyers[2] intentionally have NO events today, so the
    // "Bugungi rejalar" empty state + "Kalendar ochish" CTA can be verified.
    { lawyer: lawyers[0], title: 'Shartnoma loyihasini yakunlash', hour: 17, minute: 30, durationMin: 30, type: 'task', pastWeek: true },
  ];

  let seq = 0;
  for (const event of events) {
    seq += 1;
    const day = new Date(today);
    if (event.pastWeek) day.setDate(day.getDate() - 3);
    const start = new Date(day);
    start.setHours(event.hour, event.minute, 0, 0);
    const end = plusMinutes(start, event.durationMin);

    await db.collection('calendar_events').doc(`mvp_cal_${String(seq).padStart(2, '0')}`).set({
      lawyerId: event.lawyer.uid,
      title: event.title,
      description: '',
      type: event.type,
      startTime: ts(start),
      endTime: ts(end),
      date: ts(day),
      status: event.pastWeek ? 'completed' : 'scheduled',
    });
  }
}

// ---------------------------------------------------------------------------
// Main orchestration
// ---------------------------------------------------------------------------
async function main() {
  console.log('Seeding Firebase Auth + Firestore users...');
  const lawyers = [];
  for (let i = 0; i < LAWYER_SEED.length; i += 1) {
    lawyers.push(await seedLawyer(LAWYER_SEED[i], i));
    console.log(`  lawyer ${LAWYER_SEED[i].phone} -> ${lawyers[i].uid}`);
  }
  const clients = [];
  for (let i = 0; i < CLIENT_SEED.length; i += 1) {
    clients.push(await seedClient(CLIENT_SEED[i], i));
    console.log(`  client ${CLIENT_SEED[i].phone} -> ${clients[i].uid}`);
  }

  console.log('\nSeeding legal_requests (cases)...');
  const plans = buildCasePlan(lawyers, clients);

  let caseSequence = 0;
  let counts = {
    waiting_for_offers: 0,
    pending: 0,
    lawyer_rejected: 0,
    active: 0,
    completed: 0,
    cancelled: 0,
  };
  let totalMessages = 0;
  let totalTasks = 0;

  for (let i = 0; i < plans.length; i += 1) {
    const plan = plans[i];
    const caseId = `mvp_case_${String(i + 1).padStart(2, '0')}`;
    const title = nextTitle(plan.category);
    const createdAt = daysAgo(plan.createdDaysAgo, 9, 30);

    const baseData = {
      id: caseId,
      clientId: plan.client.uid,
      clientName: `${plan.client.firstName} ${plan.client.lastName}`,
      clientPhone: normalizePhone(plan.client.phone),
      lawyerId: null,
      lawyerName: null,
      title,
      description:
        `${title} bo'yicha yuridik yordam kerak. Vaziyat tafsilotlari va zarur hujjatlar ` +
        'advokat bilan suhbat davomida taqdim etiladi.',
      category: plan.category,
      files: [],
      unreadClient: 0,
      unreadLawyer: 0,
      isArchived: false,
      isDeleted: false,
      isPinned: Boolean(plan.pinned),
      // CRM/Admin/Analytics bookkeeping (see accept_legal_request_case_service.dart,
      // create_legal_request.dart, firestore_legal_request_repository.dart).
      invitedLawyerIds: [],
      assignedLawyerIds: [],
      rejectedLawyerIds: [],
      lastActivity: ts(createdAt),
      createdAt: ts(createdAt),
      updatedAt: ts(createdAt),
    };

    if (plan.status === 'waiting_for_offers') {
      // Public marketplace request — no target lawyer.
      Object.assign(baseData, {
        status: LegalRequestStatus.waitingForOffers,
        requestType: LegalRequestTypes.public,
        budget: plan.budget,
        currency: 'UZS',
      });
      counts.waiting_for_offers += 1;
    } else if (plan.status === 'pending') {
      // Private request sent to one lawyer, awaiting their decision.
      Object.assign(baseData, {
        status: LegalRequestStatus.pending,
        requestType: LegalRequestTypes.direct,
        targetLawyerId: plan.targetLawyer.uid,
        targetLawyerName: `${plan.targetLawyer.firstName} ${plan.targetLawyer.lastName}`,
        targetLawyerPhoto: `https://i.pravatar.cc/300?u=${plan.targetLawyer.key}`,
        invitedLawyerIds: [plan.targetLawyer.uid],
      });
      counts.pending += 1;
    } else if (plan.status === 'lawyer_rejected') {
      Object.assign(baseData, {
        status: LegalRequestStatus.lawyerRejected,
        requestType: LegalRequestTypes.direct,
        invitedLawyerIds: [plan.rejectedBy.uid],
        rejectedLawyerIds: [plan.rejectedBy.uid],
        rejectedBy: plan.rejectedBy.uid,
        rejectedAt: ts(daysAgo(plan.createdDaysAgo - 1, 14, 0)),
      });
      counts.lawyer_rejected += 1;
    } else {
      // active / completed / cancelled — all go through "accepted" first,
      // exactly like AcceptLegalRequestCaseService.acceptAndCreateCase().
      caseSequence += 1;
      const caseNumber = caseNumberFor(caseSequence);
      const acceptedAt = daysAgo(plan.acceptedDaysAgo, 10, 0);

      Object.assign(baseData, {
        status:
          plan.status === 'completed'
            ? CaseStatus.completed
            : plan.status === 'cancelled'
              ? CaseStatus.cancelled
              : CaseStatus.active,
        requestType: LegalRequestTypes.public,
        lawyerId: plan.lawyer.uid,
        lawyerName: `${plan.lawyer.firstName} ${plan.lawyer.lastName}`,
        lawyerPhone: normalizePhone(plan.lawyer.phone),
        caseNumber,
        invitedLawyerIds: [plan.lawyer.uid],
        assignedLawyerIds: [plan.lawyer.uid],
        paymentStatus:
          plan.payment === 'paid'
            ? PaymentStatus.paid
            : plan.payment === 'requested' || plan.payment === 'partial'
              ? PaymentStatus.requested
              : PaymentStatus.pending,
        paymentAmount: plan.amount || null,
        paidAmount: plan.paid || 0,
        paymentMethod: plan.paid ? 'Click' : null,
        paymentRequestedAt: plan.payment && plan.payment !== 'none' ? ts(daysAgo(plan.acceptedDaysAgo, 15, 0)) : null,
        paymentPaidAt: plan.paid ? ts(plusMinutes(daysAgo(plan.acceptedDaysAgo, 15, 0), 60 * 24)) : null,
        paymentRequestedBy: plan.payment && plan.payment !== 'none' ? plan.lawyer.uid : null,
        paymentServiceId: plan.payment && plan.payment !== 'none' ? 'court' : '',
        paymentServiceName: plan.payment && plan.payment !== 'none' ? 'Sudda vakillik qilish' : '',
        acceptedAt: ts(acceptedAt),
      });

      if (plan.status === 'completed') {
        const completedAt = daysAgo(plan.completedDaysAgo, 16, 0);
        baseData.completedAt = ts(completedAt);
        baseData.closedAt = ts(completedAt);
        baseData.completedBy = plan.lawyer.uid;
        counts.completed += 1;
      } else if (plan.status === 'cancelled') {
        const cancelledAt = daysAgo(plan.cancelledDaysAgo, 16, 0);
        baseData.closedAt = ts(cancelledAt);
        counts.cancelled += 1;
      } else {
        counts.active += 1;
      }
    }

    await db.collection('legal_requests').doc(caseId).set(baseData);

    // Chat + tasks + payments only make sense once a lawyer is attached.
    if (plan.lawyer) {
      const chatSummary = await seedChatForCase(caseId, plan.client, plan.lawyer, plan);
      if (chatSummary.lastMessage) {
        totalMessages += CHAT_SCRIPTS[plan.chat](plan.client, plan.lawyer).length + (plan.voice ? 1 : 0) + (plan.image ? 1 : 0);
        await db.collection('legal_requests').doc(caseId).update({
          lastMessage: chatSummary.lastMessage,
          lastMessageTime: ts(chatSummary.lastMessageAt),
          lastSenderId: chatSummary.lastSenderId,
          lastSenderRole: chatSummary.lastSenderRole,
          unreadClient: chatSummary.unreadClient,
          unreadLawyer: chatSummary.unreadLawyer,
          lastActivity: ts(chatSummary.lastMessageAt),
        });
      }

      totalTasks += await seedTasksForCase(caseId, plan.lawyer.uid, plan);
      await seedPaymentsForCase(caseId, baseData.caseNumber, plan.client, plan.lawyer, plan);
      await seedRatingForCase(caseId, plan.client, plan.lawyer, plan);
    }

    console.log(`  [${i + 1}/${plans.length}] ${caseId} (${plan.category}) -> status=${plan.status}`);
  }

  // Keep the shared case-number counter consistent with what we just wrote.
  await db.collection('_counters').doc('caseNumber').set({ lastNumber: caseSequence }, { merge: true });

  // -------------------------------------------------------------------------
  // Notifications — a realistic, mixed read/unread stream per case event.
  // -------------------------------------------------------------------------
  console.log('\nSeeding notifications...');
  let notifCount = 0;
  for (let i = 0; i < plans.length; i += 1) {
    const plan = plans[i];
    const caseId = `mvp_case_${String(i + 1).padStart(2, '0')}`;

    if (plan.status === 'lawyer_rejected') {
      await writeNotification({
        userId: plan.client.uid,
        role: NotificationRoles.client,
        type: NotificationTypes.requestRejected,
        title: 'Murojaat rad etildi',
        body: 'Afsuski advokat murojaatingizni rad etdi. Boshqa advokatga yuborishingiz mumkin.',
        caseId,
        targetScreen: NotificationTargets.caseWorkspace,
        createdAt: daysAgo(plan.createdDaysAgo - 1, 14, 5),
        isRead: i % 2 === 0,
      });
      notifCount += 1;
    }

    if (plan.status === 'pending') {
      await writeNotification({
        userId: plan.targetLawyer.uid,
        role: NotificationRoles.lawyer,
        type: NotificationTypes.directLegalRequest,
        title: 'Yangi shaxsiy murojaat',
        body: `${plan.client.firstName} ${plan.client.lastName}: ${plan.category}`,
        caseId,
        createdAt: daysAgo(plan.createdDaysAgo, 9, 45),
        isRead: false,
      });
      notifCount += 1;
    }

    if (plan.lawyer && (plan.status === 'active' || plan.status === 'completed' || plan.status === 'cancelled')) {
      await writeNotification({
        userId: plan.client.uid,
        role: NotificationRoles.client,
        type: NotificationTypes.requestAccepted,
        title: 'Advokat murojaatingizni qabul qildi',
        body: `${plan.lawyer.firstName} ${plan.lawyer.lastName} ishingizni qabul qildi.`,
        caseId,
        targetScreen: NotificationTargets.caseWorkspace,
        createdAt: daysAgo(plan.acceptedDaysAgo, 10, 5),
        isRead: true,
      });
      notifCount += 1;

      if (plan.chat) {
        await writeNotification({
          userId: plan.client.uid,
          role: NotificationRoles.client,
          type: NotificationTypes.newMessage,
          title: 'Yangi xabar',
          body: 'Advokatingizdan yangi xabar keldi.',
          caseId,
          targetScreen: NotificationTargets.chat,
          createdAt: plusMinutes(daysAgo(plan.acceptedDaysAgo, 11, 0), 30),
          isRead: i % 3 !== 0,
        });
        notifCount += 1;
      }

      if (plan.payment && plan.payment !== 'none') {
        await writeNotification({
          userId: plan.client.uid,
          role: NotificationRoles.client,
          type: NotificationTypes.paymentRequested,
          title: "To'lov talabi",
          body: `${plan.amount.toLocaleString('ru-RU')} so'm to'lov talab qilindi.`,
          caseId,
          targetScreen: NotificationTargets.payment,
          createdAt: daysAgo(plan.acceptedDaysAgo, 15, 5),
          isRead: plan.payment === 'paid',
        });
        notifCount += 1;
      }
      if (plan.paid) {
        await writeNotification({
          userId: plan.lawyer.uid,
          role: NotificationRoles.lawyer,
          type: NotificationTypes.paymentCompleted,
          title: "To'lov amalga oshirildi",
          body: `${plan.paid.toLocaleString('ru-RU')} so'm to'lov qabul qilindi.`,
          caseId,
          targetScreen: NotificationTargets.caseWorkspace,
          createdAt: plusMinutes(daysAgo(plan.acceptedDaysAgo, 15, 5), 60 * 24),
          isRead: plan.status === 'completed',
        });
        notifCount += 1;
      }
      if (plan.status === 'completed') {
        await writeNotification({
          userId: plan.client.uid,
          role: NotificationRoles.client,
          type: NotificationTypes.caseCompleted,
          title: 'Ish yakunlandi',
          body: `Ishingiz advokat tomonidan yakunlandi.${plan.rating ? '' : ' Iltimos, advokatni baholang.'}`,
          caseId,
          targetScreen: plan.rating ? NotificationTargets.caseWorkspace : NotificationTargets.rating,
          createdAt: daysAgo(plan.completedDaysAgo, 16, 10),
          isRead: Boolean(plan.rating),
        });
        notifCount += 1;
      }
    }
  }
  console.log(`  wrote ${notifCount} notifications`);

  // -------------------------------------------------------------------------
  // Apply accumulated rating aggregates onto each lawyer document.
  // -------------------------------------------------------------------------
  console.log('\nApplying rating aggregates to lawyer profiles...');
  for (const lawyer of lawyers) {
    const acc = ratingAccumulator[lawyer.uid];
    if (!acc) continue;
    const average = Number((acc.sum / acc.count).toFixed(2));
    await db.collection('lawyers').doc(lawyer.uid).update({
      averageRating: average,
      rating: average,
      reviewCount: acc.count,
      updatedAt: ts(daysAgo(1)),
    });
  }

  // completedCases per lawyer (denormalized stat shown on profile/dashboard).
  const completedByLawyer = {};
  for (const plan of plans) {
    if (plan.status === 'completed' && plan.lawyer) {
      completedByLawyer[plan.lawyer.uid] = (completedByLawyer[plan.lawyer.uid] || 0) + 1;
    }
  }
  for (const [lawyerUid, count] of Object.entries(completedByLawyer)) {
    await db.collection('lawyers').doc(lawyerUid).update({ completedCases: count });
  }

  console.log('\nSeeding calendar events...');
  await seedCalendarEvents(lawyers);

  // -------------------------------------------------------------------------
  // Final summary
  // -------------------------------------------------------------------------
  const paymentsSnapshot = await db.collection('payments').where('id', '>=', 'mvp_pay_').where('id', '<', 'mvp_pay_\uf8ff').get();
  const notificationsSnapshot = await db.collection('notifications').where('id', '>=', 'mvp_notif_').where('id', '<', 'mvp_notif_\uf8ff').get();
  const ratingsSnapshot = await db.collection('ratings').where('id', '>=', 'mvp_rating_').where('id', '<', 'mvp_rating_\uf8ff').get();

  console.log('\n============================================================');
  console.log('SEED COMPLETE');
  console.log('============================================================');
  console.log(`Lawyers created/updated:      ${lawyers.length}`);
  console.log(`Clients created/updated:      ${clients.length}`);
  console.log(`Legal cases created:          ${plans.length}`);
  console.log(`  - waiting_for_offers:       ${counts.waiting_for_offers}`);
  console.log(`  - pending (lawyer invited): ${counts.pending}`);
  console.log(`  - lawyer_rejected:          ${counts.lawyer_rejected}`);
  console.log(`  - active:                   ${counts.active}`);
  console.log(`  - completed:                 ${counts.completed}`);
  console.log(`  - cancelled:                 ${counts.cancelled}`);
  console.log(`Chat messages written:        ${totalMessages}`);
  console.log(`CRM tasks written:             ${totalTasks}`);
  console.log(`Payment ledger entries:        ${paymentsSnapshot.size}`);
  console.log(`Notifications written:         ${notificationsSnapshot.size}`);
  console.log(`Ratings written:               ${ratingsSnapshot.size}`);
  console.log(`Case number counter set to:    ${caseSequence}`);
  console.log('\nAll dashboard/statistics screens read these documents live via');
  console.log('Firestore streams, so every stat (income, case counts, profile');
  console.log('completion, unread badges, etc.) will now be driven by this real data.');
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('\nSeed failed:', error);
    process.exit(1);
  });
