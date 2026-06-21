import 'package:cloud_firestore/cloud_firestore.dart';


Future<void> backfillShareIdField() async {
  final db = FirebaseFirestore.instance;
  final snapshot = await db.collection('tasks').get();

  final missing = snapshot.docs
      .where((doc) => !doc.data().containsKey('shareId'))
      .toList();

  if (missing.isEmpty) {
    // ignore: avoid_print
    print('Nothing to backfill — every task already has shareId.');
    return;
  }

  // Firestore batches cap at 500 writes; chunk defensively.
  const chunkSize = 450;
  for (var i = 0; i < missing.length; i += chunkSize) {
    final chunk = missing.sublist(
      i,
      i + chunkSize > missing.length ? missing.length : i + chunkSize,
    );
    final batch = db.batch();
    for (final doc in chunk) {
      batch.update(doc.reference, {'shareId': null});
    }
    await batch.commit();
    // ignore: avoid_print
    print('Backfilled ${chunk.length} tasks '
        '(${i + chunk.length}/${missing.length})');
  }

  // ignore: avoid_print
  print('Backfill complete: ${missing.length} task(s) updated.');
}
