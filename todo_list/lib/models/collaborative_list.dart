import 'package:cloud_firestore/cloud_firestore.dart';

class CollaborativeList {
  final String id;
  final String name;
  final String ownerUid;
  final List<String> memberUids;
  final DateTime createdAt;

  CollaborativeList({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.memberUids,
    required this.createdAt,
  });

  // Convert the collaborative list into a Firestore document.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ownerUid': ownerUid,
      'memberUids': memberUids,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Convert a Firestore document into a CollaborativeList object.
  factory CollaborativeList.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return CollaborativeList(
      id: id,
      name: map['name'] ?? '',
      ownerUid: map['ownerUid'] ?? '',
      memberUids: List<String>.from(map['memberUids'] ?? []),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}