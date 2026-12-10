import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:todo_list/models/activity_log.dart';

class ActivityActions {
  CollectionReference<Map<String, dynamic>> _entries(String listId) {
    return FirebaseFirestore.instance
        .collection('lists')
        .doc(listId)
        .collection('activity');
  }

  Stream<List<ActivityLog>> watchHistory(String listId) {
    return _entries(listId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs) ActivityLog.fromMap(doc.data()),
          ],
        );
  }

  DocumentReference<Map<String, dynamic>> newEntry(String listId) {
    return _entries(listId).doc();
  }

  Map<String, dynamic> entryData({
    required String actorUid,
    required String taskId,
    required String taskTitle,
    required TaskActivity action,
  }) {
    return {
      'actorUid': actorUid,
      'taskId': taskId,
      'taskTitle': taskTitle,
      'action': action.name,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
