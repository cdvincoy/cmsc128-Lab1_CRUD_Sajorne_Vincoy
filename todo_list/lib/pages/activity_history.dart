import 'package:flutter/material.dart';
import 'package:todo_list/models/activity_log.dart';
import 'package:todo_list/service/activity_actions.dart';
import 'package:todo_list/service/list_actions.dart';

class ActivityHistoryPage extends StatefulWidget {
  const ActivityHistoryPage({super.key, required this.listId});

  final String listId;

  @override
  State<ActivityHistoryPage> createState() => _ActivityHistoryPageState();
}

class _ActivityHistoryPageState extends State<ActivityHistoryPage> {
  final listActions = ListActions();
  final actorNames = <String, Future<String?>>{};
  late final history = ActivityActions().watchHistory(widget.listId);

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFFF7F7F9);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        title: const Text('Activity History'),
      ),
      body: StreamBuilder<List<ActivityLog>>(
        stream: history,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load activity history.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return const Center(child: Text('No activity yet.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final actorName = actorNames.putIfAbsent(
                entry.actorUid,
                () => listActions.watchMemberName(entry.actorUid).first,
              );
              final action = switch (entry.action) {
                TaskActivity.created => 'created',
                TaskActivity.edited => 'edited',
                TaskActivity.completed => 'completed',
                TaskActivity.reopened => 'reopened',
                TaskActivity.deleted => 'deleted',
              };
              final createdAt = entry.createdAt?.toLocal();
              final localizations = MaterialLocalizations.of(context);
              final date = createdAt == null
                  ? 'Saving…'
                  : '${localizations.formatShortDate(createdAt)} • '
                        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(createdAt))}';

              return Card(
                color: Colors.white,
                elevation: 0,
                child: ListTile(
                  leading: const Icon(Icons.history, color: Color(0xFF002366)),
                  title: FutureBuilder<String?>(
                    future: actorName,
                    builder: (context, name) => Text(
                      '${name.data ?? 'A member'} $action "${entry.taskTitle}"',
                    ),
                  ),
                  subtitle: Text(date),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
