import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  final String id;
  final String ownerUid;        // added ownerUid field to identify which Firebase user owns each task
  final String? listId;
  final String title;
  final DateTime dueDate;
  final DateTime timeCreated;
  final String category;
  final String priority;
  final bool isCompleted;

  Task({
    required this.id,
    required this.ownerUid,
    this.listId,
    required this.title,
    required this.dueDate,
    required this.timeCreated,
    required this.category,
    required this.priority,
    required this.isCompleted,
  });

  // Convert the task into a Firestore document.
  Map<String, dynamic> toMap() {
    return {
      'ownerUid': ownerUid,
      'listId': listId,
      'title': title,
      'dueDate': dueDate,
      'timeCreated': timeCreated,
      'category': category,
      'priority': priority,
      'isCompleted': isCompleted,
    };
  }

  // Convert a Firestore document into a Task object.
  factory Task.fromMap(String id, Map<String, dynamic> map) {
    return Task(
      id: id,
      ownerUid: map['ownerUid'] ?? '',
      listId: map['listId'],
      title: map['title'] ?? '',
      dueDate: (map['dueDate'] as Timestamp).toDate(),
      timeCreated: (map['timeCreated'] as Timestamp).toDate(),
      category: map['category'] ?? '',
      priority: map['priority'] ?? '',
      isCompleted: map['isCompleted'] ?? false,
    );
  }
}
