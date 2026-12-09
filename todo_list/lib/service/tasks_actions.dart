import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:todo_list/models/activity_log.dart';
import 'package:todo_list/models/collaborative_list.dart';
import 'package:todo_list/models/task.dart';
import 'package:todo_list/service/activity_actions.dart';

typedef CalendarLists = ({
  List<CollaborativeList> lists,
  List<Task> tasks,
  bool hasTaskError,
});

class TasksActions {
  final activityActions = ActivityActions();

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

    final members = List<String>.from(snapshot.data()?['memberUids'] ?? []);

    return members.contains(_currentUid);
  }

  // Read an existing task the current user can manage.
  Future<DocumentSnapshot<Map<String, dynamic>>> _accessibleTask(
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
        throw StateError('Only the task owner can change this task.');
      }
    } else {
      final isMember = await _isListMember(listId);

      if (!isMember) {
        throw StateError('You are not a member of this list.');
      }
    }

    return snapshot;
  }

  Future<void> _writeTask({
    required DocumentReference<Map<String, dynamic>> taskRef,
    required String? listId,
    required String title,
    required TaskActivity action,
    Map<String, dynamic>? data,
  }) {
    final batch = FirebaseFirestore.instance.batch();
    switch (action) {
      case TaskActivity.created:
        batch.set(taskRef, data!);
      case TaskActivity.deleted:
        batch.delete(taskRef);
      case TaskActivity.edited:
      case TaskActivity.completed:
      case TaskActivity.reopened:
        batch.update(taskRef, data!);
    }

    if (listId != null) {
      batch.set(
        activityActions.newEntry(listId),
        activityActions.entryData(
          actorUid: _currentUid,
          taskId: taskRef.id,
          taskTitle: title,
          action: action,
        ),
      );
    }

    return batch.commit();
  }

  // Create a task owned by the current user.
  Future<void> createTask(Task task) async {
    final uid = _currentUid;

    if (task.ownerUid != uid) {
      throw StateError('Task owner does not match the current user.');
    }

    if (task.listId != null) {
      final isMember = await _isListMember(task.listId!);

      if (!isMember) {
        throw StateError('You are not a member of this list.');
      }
    }

    await _writeTask(
      taskRef: tasksCollection.doc(),
      listId: task.listId,
      title: task.title,
      action: TaskActivity.created,
      data: task.toMap(),
    );
  }

  // Update a personal or collaborative task.
  Future<void> updateTask(Task task) async {
    final snapshot = await _accessibleTask(task.id);
    final existingData = snapshot.data()!;

    if (task.ownerUid != existingData['ownerUid'] ||
        task.listId != existingData['listId']) {
      throw StateError('Task ownership and list assignment cannot be changed.');
    }

    final update = task.toMap();
    if (task.listId != null) {
      final previous = Task.fromMap(snapshot.id, existingData);
      if (task.title == previous.title &&
          task.category == previous.category &&
          task.priority == previous.priority &&
          task.dueDate.isAtSameMomentAs(previous.dueDate) &&
          task.timeCreated.isAtSameMomentAs(previous.timeCreated)) {
        return;
      }
      update.remove('isCompleted');
    }
    await _writeTask(
      taskRef: snapshot.reference,
      listId: task.listId,
      title: task.title,
      action: TaskActivity.edited,
      data: update,
    );
  }

  // Delete a personal or collaborative task.
  Future<void> deleteTask(String taskId) async {
    final snapshot = await _accessibleTask(taskId);
    final task = snapshot.data()!;
    await _writeTask(
      taskRef: snapshot.reference,
      listId: task['listId'] as String?,
      title: task['title'] as String,
      action: TaskActivity.deleted,
    );
  }

  // Restore a deleted task.
  // Only its original creator can restore it.
  Future<void> undoDelete(Task task) async {
    if (task.ownerUid != _currentUid) {
      throw StateError('Only the original task creator can restore this task.');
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
  Future<void> completeTask(String taskId, bool isCompleted) async {
    final snapshot = await _accessibleTask(taskId);
    final task = snapshot.data()!;
    if (task['listId'] != null && task['isCompleted'] == isCompleted) return;
    await _writeTask(
      taskRef: snapshot.reference,
      listId: task['listId'] as String?,
      title: task['title'] as String,
      action: isCompleted ? TaskActivity.completed : TaskActivity.reopened,
      data: {'isCompleted': isCompleted},
    );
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
    return tasksCollection.where('listId', isEqualTo: listId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return Task.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  Stream<CalendarLists> watchCalendarLists(
    Stream<List<CollaborativeList>> memberships,
  ) {
    return Stream.multi((controller) {
      final subscriptions = <String, StreamSubscription<List<Task>>>{};
      final tasksByList = <String, List<Task>>{};
      final failedLists = <String>{};
      List<CollaborativeList> lists = [];
      var stopped = false;

      void publish() {
        if (stopped) return;
        controller.add((
          lists: lists,
          tasks: [for (final tasks in tasksByList.values) ...tasks],
          hasTaskError: failedLists.isNotEmpty,
        ));
      }

      final membershipSubscription = memberships.listen(
        (updatedLists) {
          lists = updatedLists;
          final ids = lists.map((list) => list.id).toSet();
          for (final id in subscriptions.keys.toList()) {
            if (ids.contains(id)) continue;
            unawaited(subscriptions.remove(id)!.cancel());
            tasksByList.remove(id);
            failedLists.remove(id);
          }

          for (final id in ids) {
            subscriptions.putIfAbsent(id, () {
              return readCollaborativeTasks(id).listen(
                (tasks) {
                  failedLists.remove(id);
                  tasksByList[id] = tasks;
                  publish();
                },
                onError: (Object error) {
                  tasksByList.remove(id);
                  failedLists.add(id);
                  publish();
                },
              );
            });
          }
          publish();
        },
        onError: (Object error, StackTrace stack) {
          for (final subscription in subscriptions.values) {
            unawaited(subscription.cancel());
          }
          subscriptions.clear();
          tasksByList.clear();
          failedLists.clear();
          lists = [];
          if (!stopped) controller.addError(error, stack);
        },
      );

      controller.onCancel = () async {
        stopped = true;
        await Future.wait([
          membershipSubscription.cancel(),
          for (final subscription in subscriptions.values)
            subscription.cancel(),
        ]);
      };
    });
  }
}
