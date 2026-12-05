/*
 * Source logika Cloud Functions Talentara.
 * Salin file ini ke functions/index.js setelah menjalankan `firebase init functions`.
 * Dependency runtime yang diperlukan dijelaskan pada FIREBASE_SETUP_REQUIRED.md.
 */
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require('firebase-functions/v2/firestore');
const { setGlobalOptions } = require('firebase-functions/v2/options');

initializeApp();
setGlobalOptions({ region: 'asia-southeast2', maxInstances: 10 });

const db = getFirestore();

function clean(value, maximum = 500) {
  return String(value ?? '').trim().slice(0, maximum);
}

function validEmail(value) {
  return typeof value === 'string' && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
}

function escapeHtml(value) {
  return clean(value, 5000)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#039;');
}

async function queueEmail(recipients, subject, text) {
  const to = [...new Set(recipients.filter(validEmail))];
  if (to.length === 0) return;
  await db.collection('mail').add({
    to,
    message: {
      subject: clean(subject, 200),
      text: clean(text, 5000),
      html: `<p>${escapeHtml(text).replaceAll('\n', '<br>')}</p>`,
    },
    createdAt: FieldValue.serverTimestamp(),
  });
}

async function ownerEmail(uid) {
  const profile = await db.collection('users').doc(uid).get();
  const email = profile.data()?.email;
  return validEmail(email) ? email : null;
}

async function participantEmails(uid, participantIds) {
  const ids = [...new Set(Array.isArray(participantIds) ? participantIds : [])]
    .filter((id) => typeof id === 'string' && id.length > 0)
    .slice(0, 50);
  if (ids.length === 0) return [];
  const refs = ids.map((id) =>
    db.doc(`workspaces/${uid}/employees/${id}`),
  );
  const snapshots = await db.getAll(...refs);
  return snapshots
    .map((snapshot) => snapshot.data()?.email)
    .filter(validEmail);
}

async function pushToWorkspace(uid, notificationId, payload) {
  const devices = await db
    .collection(`workspaces/${uid}/devices`)
    .where('enabled', '==', true)
    .limit(500)
    .get();
  const records = devices.docs
    .map((document) => ({
      document,
      fid: document.data().installationId,
    }))
    .filter((item) => typeof item.fid === 'string' && item.fid.length > 0);
  if (records.length === 0) return;

  const response = await getMessaging().sendEachForMulticast({
    fids: records.map((item) => item.fid),
    notification: { title: payload.title, body: payload.body },
    data: {
      notificationId,
      title: payload.title,
      body: payload.body,
      kind: payload.kind,
      route: payload.route ?? '',
      entityId: payload.entityId ?? '',
    },
    android: {
      priority: 'high',
    },
  });

  const invalid = [];
  response.responses.forEach((result, index) => {
    const code = result.error?.code;
    if (
      code === 'messaging/registration-token-not-registered' ||
      code === 'messaging/invalid-registration-token'
    ) {
      invalid.push(records[index].document.ref);
    }
  });
  if (invalid.length > 0) {
    const batch = db.batch();
    invalid.forEach((reference) => batch.delete(reference));
    await batch.commit();
  }
}

async function notify(uid, payload) {
  const reference = db.collection(`workspaces/${uid}/notifications`).doc();
  const normalized = {
    kind: clean(payload.kind, 40) || 'system',
    title: clean(payload.title, 160),
    body: clean(payload.body, 1000),
    entityId: payload.entityId ? clean(payload.entityId, 200) : null,
    route: payload.route ? clean(payload.route, 80) : null,
    readAt: null,
    createdAt: FieldValue.serverTimestamp(),
  };
  await reference.set(normalized);
  try {
    await pushToWorkspace(uid, reference.id, normalized);
  } catch (error) {
    console.error('Push notification failed', { uid, error });
  }
  return reference.id;
}

exports.onUserProfileCreated = onDocumentCreated('users/{uid}', async (event) => {
  const uid = event.params.uid;
  const profile = event.data?.data();
  if (!profile) return;
  const name = clean(profile.displayName, 120) || 'HR Administrator';
  await notify(uid, {
    kind: 'account',
    title: 'Selamat datang di Talentara',
    body: `Workspace ${name} telah aktif. Lengkapi data karyawan dan mulai TNA.`,
  });
  await queueEmail(
    [profile.email],
    'Selamat datang di Talentara',
    `Halo ${name},\n\nAkun HR Talentara Anda telah dibuat. Setelah email terverifikasi, Anda dapat mengelola data karyawan, TNA, dan pelatihan.`,
  );
});

exports.onEmployeeCreated = onDocumentCreated(
  'workspaces/{uid}/employees/{employeeId}',
  async (event) => {
    const employee = event.data?.data();
    if (!employee) return;
    await notify(event.params.uid, {
      kind: 'employee',
      title: 'Karyawan baru ditambahkan',
      body: `${clean(employee.name, 120)} telah masuk ke workspace HR.`,
      route: 'employees',
      entityId: event.params.employeeId,
    });
  },
);

exports.onEmployeeAssessmentUpdated = onDocumentUpdated(
  'workspaces/{uid}/employees/{employeeId}',
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;
    if (JSON.stringify(before.assessment) === JSON.stringify(after.assessment)) return;
    const ratings = Array.isArray(after.assessment?.ratings)
      ? after.assessment.ratings
      : [];
    const weight = ratings.reduce((sum, item) => sum + Number(item.importance || 0), 0);
    const weightedGap = ratings.reduce(
      (sum, item) =>
        sum +
        Math.max(0, Number(item.target || 0) - Number(item.current || 0)) *
          Number(item.importance || 0),
      0,
    );
    const score = weight === 0 ? 0 : (weightedGap / (4 * weight)) * 100;
    if (score < 50) return;
    const name = clean(after.name, 120);
    await notify(event.params.uid, {
      kind: 'assessment',
      title: 'Prioritas TNA tinggi',
      body: `${name} memiliki skor kebutuhan pelatihan ${score.toFixed(0)}.`,
      route: 'tna',
      entityId: event.params.employeeId,
    });
    const email = await ownerEmail(event.params.uid);
    await queueEmail(
      email ? [email] : [],
      'Talentara: Prioritas TNA tinggi',
      `${name} memiliki skor kebutuhan pelatihan ${score.toFixed(0)}. Buka menu TNA untuk meninjau rekomendasi.`,
    );
  },
);

exports.onTrainingCreated = onDocumentCreated(
  'workspaces/{uid}/trainings/{trainingId}',
  async (event) => {
    const training = event.data?.data();
    if (!training) return;
    await notify(event.params.uid, {
      kind: 'training',
      title: 'Draf pelatihan tersimpan',
      body: `${clean(training.title, 200)} siap ditinjau dan dijadwalkan.`,
      route: 'training',
      entityId: event.params.trainingId,
    });
  },
);

exports.onTrainingStatusUpdated = onDocumentUpdated(
  'workspaces/{uid}/trainings/{trainingId}',
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || before.status === after.status) return;
    const labels = {
      scheduled: ['Pelatihan dijadwalkan', 'telah dijadwalkan'],
      ongoing: ['Pelatihan dimulai', 'sedang berlangsung'],
      completed: ['Pelatihan selesai', 'telah selesai dan masuk ke laporan'],
    };
    const label = labels[after.status];
    if (!label) return;
    const title = clean(after.title, 200);
    await notify(event.params.uid, {
      kind: 'training',
      title: label[0],
      body: `${title} ${label[1]}.`,
      route: after.status === 'completed' ? 'reports' : 'training',
      entityId: event.params.trainingId,
    });

    const [owner, participants] = await Promise.all([
      ownerEmail(event.params.uid),
      participantEmails(event.params.uid, after.participantIds),
    ]);
    await queueEmail(
      [...(owner ? [owner] : []), ...participants],
      `Talentara: ${label[0]}`,
      `${title} ${label[1]}. Silakan buka aplikasi Talentara untuk melihat detail program.`,
    );
  },
);
