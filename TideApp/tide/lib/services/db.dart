import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class TaskService {
  final _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  // CREATE — add a task with a priority and optional due date
  Future<void> add(String title, String priority, {DateTime? dueAt}) {
    return _db.collection('tasks').add({
      'title': title,
      'priority': priority,
      'isDone': false,
      'ownerId': _uid,
      'shareId': null, // no share by default
      'dueAt': dueAt == null ? null : Timestamp.fromDate(dueAt),
      'overdueNotifiedAt': null, // set once the notifier sends a push
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // UPDATE — flip completion
  Future<void> toggleDone(String docId, bool currentStatus) {
    return _db.collection('tasks').doc(docId)
        .update({'isDone': !currentStatus});
  }

  Future<void> setDueDate(String docId, DateTime? dueAt) {
    return _db.collection('tasks').doc(docId).update({
      'dueAt': dueAt == null ? null : Timestamp.fromDate(dueAt),
      'overdueNotifiedAt': null,
    });
  }

  // DELETE — remove a task
  Future<void> remove(String docId) {
    return _db.collection('tasks').doc(docId).delete();
  }

  // LIVE READ — only this user's tasks, updating in real time
  Stream<QuerySnapshot> watch() {
    return _db.collection('tasks')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();   // add .orderBy('createdAt') once the index exists
  }

  // ── PUSH NOTIFICATIONS (FCM token registration) ────────────


  Future<void> registerFcmToken() async {
    final messaging = FirebaseMessaging.instance;

    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return; // user said no — nothing to register
    }

    final token = await messaging.getToken();
    if (token != null) {
      await _saveToken(token);
    }

    messaging.onTokenRefresh.listen(_saveToken);
  }

  Future<void> _saveToken(String token) {
    return _db.collection('users').doc(_uid).set(
      {'fcmToken': token},
      SetOptions(merge: true),
    );
  }

  // ── SHARING ──────────────────────────────────────────────

  Future<String> createShareLink(String taskId) async {
    final taskRef = _db.collection('tasks').doc(taskId);
    final taskSnap = await taskRef.get();

    if (!taskSnap.exists) {
      throw StateError('Task not found');
    }
    if (taskSnap.data()?['ownerId'] != _uid) {
      throw StateError('Only the task owner can create a share link');
    }
    final existingShareId = taskSnap.data()?['shareId'] as String?;
    if (existingShareId != null) {
      final existing =
          await _db.collection('shares').doc(existingShareId).get();
      if (existing.exists && existing.data()?['active'] == true) {
        return existingShareId;
      }
    }

    final shareRef = _db.collection('shares').doc(); // random ID
    final batch = _db.batch();
    batch.set(shareRef, {
      'taskId': taskId,
      'ownerId': _uid,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(taskRef, {'shareId': shareRef.id});
    await batch.commit();

    return shareRef.id;
  }

  Future<void> revokeShareLink(String taskId, String shareId) async {
    final taskRef = _db.collection('tasks').doc(taskId);
    final shareRef = _db.collection('shares').doc(shareId);

    final batch = _db.batch();
    batch.update(shareRef, {'active': false});
    batch.update(taskRef, {'shareId': null});
    await batch.commit();
  }

  Future<SharedTaskView> fetchSharedTask(String shareId) async {
    final shareSnap = await _db.collection('shares').doc(shareId).get();
    if (!shareSnap.exists) {
      throw StateError('This link is invalid.');
    }
    final shareData = shareSnap.data()!;
    if (shareData['active'] != true) {
      throw StateError('This link has been revoked by its owner.');
    }

    final taskId = shareData['taskId'] as String;
    final taskSnap = await _db.collection('tasks').doc(taskId).get();
    if (!taskSnap.exists) {
      throw StateError('The shared task no longer exists.');
    }

    return SharedTaskView.fromDoc(taskSnap);
  }
}
class SharedTaskView {
  final String title;
  final String priority;
  final bool isDone;

  const SharedTaskView({
    required this.title,
    required this.priority,
    required this.isDone,
  });

  factory SharedTaskView.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SharedTaskView(
      title: d['title'] ?? '',
      priority: d['priority'] ?? 'med',
      isDone: d['isDone'] ?? false,
    );
  }
}

final taskService = TaskService();
