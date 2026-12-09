import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/pages/activity_history.dart';

import 'package:todo_list/models/task.dart';
import 'package:todo_list/models/collaborative_list.dart';
import 'package:todo_list/service/list_actions.dart';
import 'package:todo_list/service/tasks_actions.dart';

class ListDetailsPage extends StatefulWidget {
  final String listId;

  const ListDetailsPage({super.key, required this.listId});

  @override
  State<ListDetailsPage> createState() => _ListDetailsPageState();
}

class _ListDetailsPageState extends State<ListDetailsPage> {
  final ListActions listActions = ListActions();
  final TasksActions tasksActions = TasksActions();
  late final listStream = listActions.watchList(widget.listId);
  late final taskStream = tasksActions.readCollaborativeTasks(widget.listId);

  bool isLoading = false;
  bool isAddingMember = false;
  bool isDeletingList = false;
  String? updatingMember;

  void returnToLists() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/tasks');
    }
  }

  Future<void> changeMembership(
    String uid,
    String name, {
    required bool leave,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(leave ? 'Leave List' : 'Remove Member'),
        content: Text(
          leave
              ? 'Leave this collaborative list? You will lose access to its shared tasks.'
              : 'Remove $name from this list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(leave ? 'LEAVE' : 'REMOVE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => updatingMember = uid);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await listActions.removeMember(widget.listId, uid);
      if (!mounted) return;
      if (leave) returnToLists();
      messenger.showSnackBar(
        SnackBar(
          content: Text(leave ? 'You left the list.' : 'Member removed.'),
        ),
      );
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              leave
                  ? 'Unable to leave the list.'
                  : 'Unable to remove the member.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => updatingMember = null);
    }
  }

  Future<void> deleteList(CollaborativeList list) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete List'),
        content: Text(
          'Delete "${list.name}" for everyone? Its shared tasks and '
          'activity history will no longer be available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => isDeletingList = true);
    try {
      await listActions.deleteList(list.id);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      returnToLists();
      messenger.showSnackBar(const SnackBar(content: Text('List deleted.')));
    } catch (_) {
      if (!mounted) return;
      setState(() => isDeletingList = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to delete the list. Try again.')),
      );
    }
  }

  Future<void> addMember() async {
    var identifier = '';
    final formKey = GlobalKey<FormState>();
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void submit() {
          if (formKey.currentState!.validate()) {
            Navigator.pop(dialogContext, identifier.trim());
          }
        }

        return AlertDialog(
          title: const Text('Invite Member'),
          content: Form(
            key: formKey,
            child: TextFormField(
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Username or email'),
              textInputAction: TextInputAction.done,
              onChanged: (value) => identifier = value,
              onFieldSubmitted: (_) => submit(),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a username or email.'
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: submit,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF002366),
              ),
              child: const Text('INVITE'),
            ),
          ],
        );
      },
    );

    if (selected == null || !mounted) return;
    setState(() => isAddingMember = true);
    var message = 'Invitation sent.';
    try {
      await listActions.inviteMember(widget.listId, selected);
    } on StateError catch (error) {
      message = error.message;
    } catch (_) {
      message = 'Unable to send the invitation. Please try again.';
    } finally {
      if (mounted) {
        setState(() => isAddingMember = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  // Add a task to the selected collaborative list.
  Future<void> addTask() async {
    final newTask = await context.push<Task>('/tasks/add');

    if (newTask == null || !mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw StateError('A signed-in user is required.');
      }

      final collaborativeTask = Task(
        id: '',
        ownerUid: user.uid,
        listId: widget.listId,
        title: newTask.title,
        dueDate: newTask.dueDate,
        timeCreated: newTask.timeCreated,
        category: newTask.category,
        priority: newTask.priority,
        isCompleted: newTask.isCompleted,
      );

      await tasksActions.createTask(collaborativeTask);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Task added successfully.')));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to add task: $error')));
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Edit a shared task.
  Future<void> editTask(Task task) async {
    final updatedTask = await context.push<Task>('/tasks/edit', extra: task);

    if (updatedTask == null || !mounted) return;

    try {
      await tasksActions.updateTask(updatedTask);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task updated successfully.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to update task: $error')));
    }
  }

  // Mark a shared task as completed or incomplete.
  Future<void> toggleTask(Task task, bool value) async {
    try {
      await tasksActions.completeTask(task.id, value);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to update task: $error')));
    }
  }

  // Delete a shared task.
  Future<void> deleteTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: Text('Are you sure you want to delete "${task.title}"?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await tasksActions.deleteTask(task.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task deleted successfully.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to delete task: $error')));
    }
  }

  // Display an individual collaborative task.
  Widget buildTaskCard(Task task) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Checkbox(
              value: task.isCompleted,
              activeColor: const Color(0xFF002366),
              onChanged: (value) {
                if (value != null) {
                  toggleTask(task, value);
                }
              },
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: task.isCompleted ? Colors.grey : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${task.category} • ${task.priority}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Due: ${task.dueDate.toLocal().toString().split(' ')[0]}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => editTask(task),
              icon: const Icon(Icons.edit_outlined, color: Color(0xFF002366)),
            ),
            IconButton(
              onPressed: () => deleteTask(task),
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            ),
          ],
        ),
      ),
    );
  }

  // Display tasks belonging to this collaborative list.
  Widget buildTaskList() {
    return StreamBuilder<List<Task>>(
      stream: taskStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load tasks.'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final tasks = snapshot.data ?? [];

        if (tasks.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No tasks yet.\nAdd a task to get started!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            return buildTaskCard(tasks[index]);
          },
        );
      },
    );
  }

  // Display the collaborative list details.
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CollaborativeList>(
      stream: listStream,
      builder: (context, snapshot) {
        if (isDeletingList ||
            (updatingMember != null &&
                updatingMember == FirebaseAuth.instance.currentUser?.uid)) {
          return Scaffold(
            appBar: AppBar(title: const Text('List Details')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('List Details')),
            body: const Center(child: Text('Unable to load this list.')),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('List Details')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final collaborativeList = snapshot.data!;
        final currentUid = FirebaseAuth.instance.currentUser?.uid;
        final isListOwner = collaborativeList.ownerUid == currentUid;

        return Scaffold(
          backgroundColor: const Color(0xFFF7F7F9),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF7F7F9),
            elevation: 0,
            title: Text(
              collaborativeList.name,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            iconTheme: const IconThemeData(color: Colors.black),
            actions: [
              IconButton(
                tooltip: 'Activity History',
                icon: const Icon(Icons.history, color: Color(0xFF002366)),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => ActivityHistoryPage(listId: widget.listId),
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // List information.
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.folder_shared_outlined,
                          color: Color(0xFF002366),
                          size: 35,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                collaborativeList.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${collaborativeList.memberUids.length} members',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isListOwner)
                          IconButton(
                            tooltip: 'Delete List',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                            onPressed: () => deleteList(collaborativeList),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // Shared tasks section.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tasks',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: isLoading ? null : addTask,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Task'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF002366),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                buildTaskList(),

                const SizedBox(height: 25),

                // Members section.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Members',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isListOwner)
                      TextButton.icon(
                        onPressed: isAddingMember ? null : addMember,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Add Members'),
                      ),
                  ],
                ),

                for (final uid in collaborativeList.memberUids)
                  _MemberCard(
                    key: ValueKey(uid),
                    uid: uid,
                    listActions: listActions,
                    isOwner: uid == collaborativeList.ownerUid,
                    isCurrentUser: uid == currentUid,
                    actionLabel: isListOwner && uid != currentUid
                        ? 'Remove'
                        : !isListOwner && uid == currentUid
                        ? 'Leave'
                        : null,
                    onAction: updatingMember == null
                        ? (name) => changeMembership(
                            uid,
                            name,
                            leave: uid == currentUid,
                          )
                        : null,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MemberCard extends StatefulWidget {
  const _MemberCard({
    super.key,
    required this.uid,
    required this.listActions,
    required this.isOwner,
    required this.isCurrentUser,
    required this.actionLabel,
    required this.onAction,
  });

  final String uid;
  final ListActions listActions;
  final bool isOwner;
  final bool isCurrentUser;
  final String? actionLabel;
  final ValueChanged<String>? onAction;

  @override
  State<_MemberCard> createState() => _MemberCardState();
}

class _MemberCardState extends State<_MemberCard> {
  late final name = widget.listActions.watchMemberName(widget.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: name,
      builder: (context, snapshot) {
        final username = snapshot.data;
        final label = username == null || username.isEmpty
            ? snapshot.connectionState == ConnectionState.waiting
                  ? 'Loading username…'
                  : 'Username unavailable'
            : username;
        final action = widget.actionLabel;
        final onAction = widget.onAction;
        return Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            title: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              widget.isOwner
                  ? 'Owner'
                  : widget.isCurrentUser
                  ? 'Member (You)'
                  : 'Member',
            ),
            trailing: action == null
                ? null
                : TextButton(
                    onPressed: onAction == null
                        ? null
                        : () => onAction(username ?? 'this member'),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: Text(action),
                  ),
          ),
        );
      },
    );
  }
}
