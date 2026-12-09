import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:todo_list/models/task.dart';

class TasksActions {
  final CollectionReference<Map<String, dynamic>> tasksCollection =
      FirebaseFirestore.instance.collection('tasks');

  final CollectionReference<Map<String, dynamic>> listsCollection =
      FirebaseFirestore.instance.collection('lists');

  // Get the current authenticated user's UID.
  String get _currentUid {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('A signed-in user is required.');
    }

    return user.uid;
  }

  // Check whether the current user belongs to a collaborative list.
  Future<bool> _isListMember(String listId) async {
    final snapshot = await listsCollection.doc(listId).get();

    if (!snapshot.exists) {
      return false;
    }

    final members = List<String>.from(
      snapshot.data()?['memberUids'] ?? [],
    );

    return members.contains(_currentUid);
  }

  // Verify that the current user can manage an existing task.
  Future<DocumentReference<Map<String, dynamic>>> _accessibleTaskRef(
    String taskId,
  ) async {
    final taskRef = tasksCollection.doc(taskId);
    final snapshot = await taskRef.get();

    if (!snapshot.exists) {
      throw StateError('Task does not exist.');
    }

    final data = snapshot.data()!;
    final listId = data['listId'];

    if (listId == null) {
      if (data['ownerUid'] != _currentUid) {
        throw StateError('You do not have access to this task.');
      }
    } else {
      final isMember = await _isListMember(listId);

      if (!isMember) {
        throw StateError('You are not a member of this list.');
      }
    }

    return taskRef;
  }

  // Create a task owned by the current user.
  Future<void> createTask(Task task) async {
    final uid = _currentUid;

    if (task.ownerUid != uid) {
      throw StateError(
        'Task owner does not match the current user.',
      );
    }

    if (task.listId != null) {
      final isMember = await _isListMember(task.listId!);

      if (!isMember) {
        throw StateError('You are not a member of this list.');
      }
    }

    await tasksCollection.add(task.toMap());
  }

  // Update a personal or collaborative task.
  Future<void> updateTask(Task task) async {
    final taskRef = await _accessibleTaskRef(task.id);
    final snapshot = await taskRef.get();
    final existingData = snapshot.data()!;

    if (task.ownerUid != existingData['ownerUid'] ||
        task.listId != existingData['listId']) {
      throw StateError(
        'Task ownership and list assignment cannot be changed.',
      );
    }

    await taskRef.update(task.toMap());
  }

  // Delete a personal or collaborative task.
  Future<void> deleteTask(String taskId) async {
    final taskRef = await _accessibleTaskRef(taskId);
    await taskRef.delete();
  }

  // Restore a deleted task.
  // Only its original creator can restore it.
  Future<void> undoDelete(Task task) async {
    if (task.ownerUid != _currentUid) {
      throw StateError(
        'Only the original task creator can restore this task.',
      );
    }

    if (task.listId != null) {
      final isMember = await _isListMember(task.listId!);

      if (!isMember) {
        throw StateError('You are not a member of this list.');
      }
    }

    await tasksCollection.doc(task.id).set(task.toMap());
  }

  // Complete or uncomplete a personal or collaborative task.
  Future<void> completeTask(
    String taskId,
    bool isCompleted,
  ) async {
    final taskRef = await _accessibleTaskRef(taskId);

    await taskRef.update({
      'isCompleted': isCompleted,
    });
  }

  // Read only the current user's personal tasks.
  Stream<List<Task>> readTasks() {
    final uid = _currentUid;

    return tasksCollection
        .where('ownerUid', isEqualTo: uid)
        .where('listId', isNull: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Task.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  // Read tasks belonging to a collaborative list.
  Stream<List<Task>> readCollaborativeTasks(String listId) {
    return tasksCollection
        .where('listId', isEqualTo: listId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Task.fromMap(doc.id, doc.data());
      }).toList();
    });
  }
}
