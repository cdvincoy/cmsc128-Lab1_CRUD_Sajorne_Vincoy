import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:todo_list/router/app_router.dart';
import 'package:todo_list/models/task.dart';
import 'package:todo_list/models/collaborative_list.dart';
import 'package:todo_list/service/tasks_actions.dart';
import 'package:todo_list/service/list_actions.dart';

enum _TaskView {
  personal('Personal'),
  collaborative('Collaborative'),
  calendar('Calendar');

  const _TaskView(this.label);

  final String label;
}

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  // Services responsible for communicating with Firestore.
  final TasksActions tasksActions = TasksActions();
  final ListActions listActions = ListActions();
  late final personalTasks = tasksActions.readTasks();
  late final collaborativeLists = listActions.readMyLists();
  late final invitations = listActions.watchInvitations();
  final respondingTo = <String>{};
  final inviterNames = <String, Future<String?>>{};
  late final calendarLists = tasksActions.watchCalendarLists(
    listActions.readMyLists(),
  );

  _TaskView selectedView = _TaskView.personal;

  // Calendar navigation and selection dates.
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();

  // Decide which page the Add button should open.
  Future<void> openAddTaskPage() async {
    // Open Create List in Collaborative mode.
    if (selectedView == _TaskView.collaborative) {
      final bool? created = await context.push<bool>(AppRoutes.createList);

      if (!mounted) return;

      if (created == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Collaborative list created successfully!'),
          ),
        );
      }

      return;
    }

    // Open Add Task in Personal or Calendar mode.
    await openTaskForm();
  }

  // Open the Add Task page and save a personal task.
  Future<void> openTaskForm() async {
    final Task? newTask = await context.push<Task>(AppRoutes.addTask);

    if (!mounted) return;

    if (newTask != null) {
      final Task taskToSave = Task(
        id: newTask.id,
        ownerUid: newTask.ownerUid,
        listId: null,
        title: newTask.title,
        dueDate: newTask.dueDate,
        timeCreated: newTask.timeCreated,
        category: newTask.category,
        priority: newTask.priority,
        isCompleted: newTask.isCompleted,
      );

      await tasksActions.createTask(taskToSave);
    }
  }

  // Show a collaborative list.
  void openList(CollaborativeList list) {
    context.push('/tasks/lists/${list.id}');
  }

  // Edit Task.
  Future<void> editTask(Task task) async {
    final Task? updatedTask = await context.push<Task>(
      AppRoutes.editTask,
      extra: task,
    );

    if (!mounted) return;

    if (updatedTask != null) {
      try {
        await tasksActions.updateTask(updatedTask);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to update the task.')),
        );
      }
    }
  }

  // Delete Task.
  Future<void> deleteTask(Task task) async {
    final confirmDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: const Text('Are you sure you want to delete this task?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('DELETE', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmDelete != true || !mounted) return;

    try {
      await tasksActions.deleteTask(task.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to delete the task.')),
      );
      return;
    }

    if (!mounted) return;

    final bool canUndo =
        task.listId == null &&
        FirebaseAuth.instance.currentUser?.uid == task.ownerUid;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Task deleted'),
        duration: const Duration(seconds: 5),
        action: canUndo
            ? SnackBarAction(
                label: 'UNDO',
                onPressed: () async {
                  await tasksActions.undoDelete(task);
                },
              )
            : null,
      ),
    );
  }

  // Complete or uncomplete a task.
  Future<void> completedTask(Task task, bool isCompleted) async {
    await tasksActions.completeTask(task.id, isCompleted);
  }

  Widget buildTaskViewSelector() {
    return Row(
      spacing: 10,
      children: [
        for (final view in _TaskView.values)
          Expanded(
            child: Semantics(
              selected: selectedView == view,
              child: TextButton(
                onPressed: () => setState(() => selectedView = view),
                style: TextButton.styleFrom(
                  backgroundColor: selectedView == view
                      ? const Color(0xFF002366)
                      : Colors.white,
                  foregroundColor: selectedView == view
                      ? Colors.white
                      : const Color(0xFF555555),
                  minimumSize: const Size(0, 45),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  shape: const StadiumBorder(),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    view.label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // Build the collaborative list cards.
  Widget buildCollaborativeLists(List<CollaborativeList> lists) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        const Text(
          'My Collaborative Lists',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (lists.isEmpty)
          const Text(
            'No collaborative lists yet. Tap + to create one.',
            style: TextStyle(color: Color(0xFF777777)),
          ),
        ...lists.map(buildCollaborativeListCard),
        const SizedBox(height: 20),
        const Text(
          'Requests',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<ListInvitation>>(
          stream: invitations,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Unable to load requests.');
            }
            final requests = snapshot.data;
            if (requests == null) return const Text('Loading requests…');
            if (requests.isEmpty) return const Text('No pending requests.');
            return Column(
              children: [
                for (final request in requests) buildInvitationCard(request),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget buildInvitationCard(ListInvitation request) {
    final busy = respondingTo.contains(request.listId);
    final inviter = inviterNames.putIfAbsent(
      request.ownerUid,
      () => listActions.watchMemberName(request.ownerUid).first,
    );
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request.listName,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            FutureBuilder<String?>(
              future: inviter,
              builder: (context, snapshot) {
                final name = snapshot.data;
                return name == null
                    ? const SizedBox.shrink()
                    : Text('Invited by $name');
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                children: [
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => respondToInvitation(request, accept: false),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Reject'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => respondToInvitation(request, accept: true),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF002366),
                    ),
                    child: const Text('Accept'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> respondToInvitation(
    ListInvitation request, {
    required bool accept,
  }) async {
    setState(() => respondingTo.add(request.listId));
    var message = accept ? 'Invitation accepted.' : 'Invitation rejected.';
    try {
      await listActions.respondToInvitation(request.listId, accept: accept);
    } catch (_) {
      message = accept
          ? 'Unable to accept this invitation. The list may be unavailable.'
          : 'Unable to reject this invitation. Try again.';
    } finally {
      if (mounted) {
        setState(() => respondingTo.remove(request.listId));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Widget buildCollaborativeListCard(CollaborativeList list) {
    return GestureDetector(
      onTap: () => openList(list),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFE8EDF7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.folder_outlined,
                color: Color(0xFF002366),
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    list.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${list.memberUids.length} members',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF777777),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF777777)),
          ],
        ),
      ),
    );
  }

  // Build the Scheduled personal task view.
  Widget buildScheduledView(
    List<Task> tasks,
    List<Task> activeTasks,
    List<Task> completedTasks,
  ) {
    if (tasks.isEmpty) {
      return const Center(
        child: Text(
          'No tasks yet.\nAdd a task to get started!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: Color(0xFF777777), height: 1.5),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        ...activeTasks.map((task) => buildTaskCard(task)),
        if (completedTasks.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Tasks Done',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...completedTasks.map((task) => buildTaskCard(task)),
        ],
      ],
    );
  }

  // Build an individual task card.
  Widget buildTaskCard(Task task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Checkbox(
            value: task.isCompleted,
            onChanged: (value) {
              completedTask(task, value ?? false);
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${task.category} • ${task.priority}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF777777),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Due: ${task.dueDate.month}/'
                  '${task.dueDate.day}/'
                  '${task.dueDate.year} '
                  '${TimeOfDay.fromDateTime(task.dueDate).format(context)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF999999),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => editTask(task),
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF002366)),
            tooltip: 'Edit task',
          ),
          IconButton(
            onPressed: () => deleteTask(task),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Delete task',
          ),
        ],
      ),
    );
  }

  // Build the Calendar view.
  Widget buildCalendarView(
    List<Task> tasks,
    List<CollaborativeList> lists, {
    required bool hasSharedError,
  }) {
    final listNames = {for (final list in lists) list.id: list.name};
    final incompleteTasks = tasks.where((task) => !task.isCompleted).toList();
    final dayTasks =
        incompleteTasks
            .where((task) => isSameDay(task.dueDate, selectedDay))
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        TableCalendar(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: focusedDay,
          rowHeight: 35,
          selectedDayPredicate: (day) {
            return isSameDay(selectedDay, day);
          },
          onDaySelected: (selected, focused) {
            setState(() {
              selectedDay = selected;
              focusedDay = focused;
            });
          },
          eventLoader: (day) {
            return incompleteTasks.where((task) {
              return isSameDay(task.dueDate, day);
            }).toList();
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Active Tasks for ${selectedDay.month}/${selectedDay.day}/${selectedDay.year}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (hasSharedError)
          const Text('Some shared tasks could not be loaded.'),
        ...dayTasks.map((task) {
          final listName = listNames[task.listId];
          final isCollaborative = task.listId != null;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: isCollaborative
                        ? 'Collaborative task'
                        : 'Personal task',
                    child: Icon(
                      isCollaborative
                          ? Icons.group_outlined
                          : Icons.person_outline,
                      color: const Color(0xFF002366),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 1,
                    height: 28,
                    child: ColoredBox(color: Color(0xFFE6E8EE)),
                  ),
                ],
              ),
              title: Text(task.title),
              subtitle: Text(
                '${task.category} • ${task.priority}'
                '${listName == null ? '' : ' • From $listName'}\n'
                '${TimeOfDay.fromDateTime(task.dueDate).format(context)}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit task',
                    onPressed: () => editTask(task),
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Color(0xFF002366),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete task',
                    onPressed: () => deleteTask(task),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // Build the personal task stream.
  Widget buildTaskStream() {
    return StreamBuilder<List<Task>>(
      stream: personalTasks,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Text('Loading your tasks...'));
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Error loading tasks'));
        }

        final tasks = snapshot.data ?? [];

        if (selectedView == _TaskView.calendar) {
          return StreamBuilder<CalendarLists>(
            stream: calendarLists,
            builder: (context, shared) {
              final data = shared.data;
              return buildCalendarView(
                [...tasks, ...?data?.tasks],
                data?.lists ?? [],
                hasSharedError:
                    shared.hasError || (data?.hasTaskError ?? false),
              );
            },
          );
        }

        final activeTasks = tasks.where((task) => !task.isCompleted).toList();

        final completedTasks = tasks.where((task) => task.isCompleted).toList();

        return buildScheduledView(tasks, activeTasks, completedTasks);
      },
    );
  }

  // Build the collaborative list stream.
  Widget buildCollaborativeListStream() {
    return StreamBuilder<List<CollaborativeList>>(
      stream: collaborativeLists,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Text('Loading collaborative lists...'));
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Error loading collaborative lists'));
        }

        final lists = snapshot.data ?? [];

        return buildCollaborativeLists(lists);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F9),
        elevation: 0,
        title: const Text(
          'Todo',
          style: TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              context.push(AppRoutes.profile);
            },
            icon: const Icon(Icons.more_vert, color: Colors.black),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Text(
              'My Tasks',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            buildTaskViewSelector(),
            const SizedBox(height: 16),
            Expanded(
              child: selectedView == _TaskView.collaborative
                  ? buildCollaborativeListStream()
                  : buildTaskStream(),
            ),
          ],
        ),
      ),

      // Context-aware Add button.
      floatingActionButton: FloatingActionButton(
        onPressed: openAddTaskPage,
        backgroundColor: const Color(0xFF002366),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
    );
  }
}
