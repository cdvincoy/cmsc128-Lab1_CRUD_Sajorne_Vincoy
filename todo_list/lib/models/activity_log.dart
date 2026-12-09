import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskActivity { created, edited, completed, reopened, deleted }

class ActivityLog {
  const ActivityLog({
    required this.actorUid,
    required this.taskTitle,
    required this.action,
    required this.createdAt,
  });

  final String actorUid;
  final String taskTitle;
  final TaskActivity action;
  final DateTime? createdAt;

  factory ActivityLog.fromMap(Map<String, dynamic> data) {
    return ActivityLog(
      actorUid: data['actorUid'] as String,
      taskTitle: data['taskTitle'] as String,
      action: TaskActivity.values.byName(data['action'] as String),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
