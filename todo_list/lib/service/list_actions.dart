import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:todo_list/models/collaborative_list.dart';

class ListActions {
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

  // Create a collaborative list owned by the current user.
  Future<void> createList(String name) async {
    final uid = _currentUid;
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw ArgumentError('List name cannot be empty.');
    }

    final newList = CollaborativeList(
      id: '',
      name: trimmedName,
      ownerUid: uid,
      memberUids: [uid],
      createdAt: DateTime.now(),
    );

    await listsCollection.add(newList.toMap());
  }

  // Retrieve collaborative lists the current user belongs to.
  Stream<List<CollaborativeList>> readMyLists() {
    final uid = _currentUid;

    return listsCollection
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return CollaborativeList.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  // Retrieve one list only if the current user is a member.
  Future<CollaborativeList> getList(String listId) async {
    final uid = _currentUid;
    final snapshot = await listsCollection.doc(listId).get();

    if (!snapshot.exists) {
      throw StateError('List does not exist.');
    }

    final collaborativeList = CollaborativeList.fromMap(
      snapshot.id,
      snapshot.data()!,
    );

    if (!collaborativeList.memberUids.contains(uid)) {
      throw StateError('You are not a member of this list.');
    }

    return collaborativeList;
  }

  // Listen to one collaborative list in real time.
  Stream<CollaborativeList> watchList(String listId) {
    final uid = _currentUid;

    return listsCollection.doc(listId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        throw StateError('List does not exist.');
      }

      final collaborativeList = CollaborativeList.fromMap(
        snapshot.id,
        snapshot.data()!,
      );

      if (!collaborativeList.memberUids.contains(uid)) {
        throw StateError('You are not a member of this list.');
      }

      return collaborativeList;
    });
  }
}
