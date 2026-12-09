import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:todo_list/models/collaborative_list.dart';

typedef ListInvitation = ({String listId, String listName, String ownerUid});

class ListActions {
  final CollectionReference<Map<String, dynamic>> listsCollection =
      FirebaseFirestore.instance.collection('lists');

  CollectionReference<Map<String, dynamic>> _requests(String uid) {
    return FirebaseFirestore.instance
        .collection('listInvitations')
        .doc(uid)
        .collection('requests');
  }

  Stream<List<ListInvitation>> watchInvitations() {
    return _requests(_currentUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              (
                listId: doc.id,
                listName: doc.data()['listName'] as String,
                ownerUid: doc.data()['ownerUid'] as String,
              ),
          ],
        );
  }

  Future<void> respondToInvitation(String listId, {required bool accept}) {
    final uid = _currentUid;
    final request = _requests(uid).doc(listId);
    if (!accept) return request.delete();

    final batch = FirebaseFirestore.instance.batch();
    batch.update(listsCollection.doc(listId), {
      'memberUids': FieldValue.arrayUnion([uid]),
    });
    batch.delete(request);
    return batch.commit();
  }

  Future<void> removeMember(String listId, String uid) {
    return listsCollection.doc(listId).update({
      'memberUids': FieldValue.arrayRemove([uid]),
    });
  }

  Stream<String?> watchMemberName(String uid) {
    return FirebaseFirestore.instance
        .collection('memberNames')
        .doc(uid)
        .snapshots()
        .map((snapshot) => snapshot.data()?['username'] as String?);
  }

  Future<void> deleteList(String listId) {
    return listsCollection.doc(listId).update({
      'memberUids': <String>[],
      'deletedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> inviteMember(String listId, String identifier) async {
    final lookupKey = identifier.trim().toLowerCase();
    if (lookupKey.isEmpty || lookupKey.contains('/')) {
      throw StateError('Enter a valid username or email.');
    }

    final list = await getList(listId);
    if (list.ownerUid != _currentUid) {
      throw StateError('Only the list owner can invite members.');
    }

    final db = FirebaseFirestore.instance;
    const server = GetOptions(source: Source.server);
    final emailMatch = lookupKey.contains('@')
        ? await db.collection('emails').doc(lookupKey).get(server)
        : null;
    final uid =
        emailMatch?.data()?['uid'] ??
        (await db.collection('usernames').doc(lookupKey).get(server))
            .data()?['uid'];
    if (uid is! String || uid.isEmpty) {
      throw StateError('No account found for that username or email.');
    }
    if (list.memberUids.contains(uid)) {
      throw StateError('This account is already a member.');
    }

    final request = _requests(uid).doc(listId);
    await db.runTransaction((transaction) async {
      final existing = await transaction.get(request);
      if (existing.exists) {
        throw StateError('This account already has a pending invitation.');
      }
      transaction.set(request, {
        'listName': list.name,
        'ownerUid': list.ownerUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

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
