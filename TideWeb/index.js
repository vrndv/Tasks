

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();
const messaging = admin.messaging();

const SWEEP_INTERVAL_MS = 60 * 1000; // check for missed overdue tasks every minute

async function notifyIfOverdue(taskDoc) {
  const task = taskDoc.data();
  if (!task) return;

  const isOverdue =
    task.dueAt && task.dueAt.toMillis() <= Date.now();
  const alreadyNotified = !!task.overdueNotifiedAt;

  if (!isOverdue || task.isDone || alreadyNotified) {
    return; // nothing to do
  }

  const ownerSnap = await db.collection('users').doc(task.ownerId).get();
  const fcmToken = ownerSnap.exists ? ownerSnap.data().fcmToken : null;

  if (!fcmToken) {
    console.warn(
      `Task ${taskDoc.id} is overdue but owner ${task.ownerId} has no fcmToken on file — skipping push.`
    );
    await taskDoc.ref.update({
      overdueNotifiedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return;
  }

  const message = {
    token: fcmToken,
    notification: {
      title: 'Task overdue',
      body: `"${task.title}" was due and is still not done.`,
    },
    data: {
      taskId: taskDoc.id,
      type: 'task_overdue',
    },
  };

  try {
    await messaging.send(message);
    await taskDoc.ref.update({
      overdueNotifiedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log(`Sent overdue push for task ${taskDoc.id} ("${task.title}")`);
  } catch (err) {

    console.error(`Failed to send push for task ${taskDoc.id}:`, err.message);
  }
}

// ── 1. real-time onCreate/onUpdate-equivalent listener ───────────

function startRealtimeListener() {

  db.collection('tasks')
    .where('isDone', '==', false)
    .where('overdueNotifiedAt', '==', null)
    .onSnapshot(
      (snapshot) => {
        snapshot.docChanges().forEach((change) => {
          // 'added' covers create, 'modified' covers update — same
          // two triggers the brief asked a Cloud Function for.
          if (change.type === 'added' || change.type === 'modified') {
            notifyIfOverdue(change.doc).catch((err) =>
              console.error('notifyIfOverdue error (listener):', err)
            );
          }
        });
      },
      (err) => {
        console.error('Firestore listener error:', err);
      }
    );
  console.log('Real-time task listener started.');
}

// ── 2. periodic sweep for tasks that went overdue while idle ────

async function runSweep() {
  const now = admin.firestore.Timestamp.now();
  try {
    const overdueQuery = await db
      .collection('tasks')
      .where('isDone', '==', false)
      .where('dueAt', '<=', now)
      .where('overdueNotifiedAt', '==', null)
      .get();

    if (overdueQuery.empty) return;

    console.log(`Sweep found ${overdueQuery.size} newly-overdue task(s).`);
    for (const doc of overdueQuery.docs) {
      await notifyIfOverdue(doc);
    }
  } catch (err) {

    console.error('Sweep query failed:', err.message);
  }
}

function startSweep() {
  runSweep(); 
  setInterval(runSweep, SWEEP_INTERVAL_MS);
  console.log(`Periodic sweep started (every ${SWEEP_INTERVAL_MS / 1000}s).`);
}

// ── entry point ───────────────────────────────────────────────

startRealtimeListener();
startSweep();

process.on('SIGINT', () => {
  console.log('Shutting down overdue notifier...');
  process.exit(0);
});
