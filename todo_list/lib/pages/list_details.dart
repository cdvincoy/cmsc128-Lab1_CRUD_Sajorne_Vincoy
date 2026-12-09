import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import 'package:todo_list/models/task.dart';
import 'package:todo_list/models/collaborative_list.dart';
import 'package:todo_list/service/list_actions.dart';
import 'package:todo_list/service/tasks_actions.dart';

class ListDetailsPage extends StatefulWidget {
  final String listId;

  const ListDetailsPage({
    super.key,
    required this.listId,
  });

  @override
  State<ListDetailsPage> createState() => _ListDetailsPageState();
}

class _ListDetailsPageState extends State<ListDetailsPage> {
  final ListActions listActions = ListActions();
  final TasksActions tasksActions = TasksActions();

  bool isLoading = false;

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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task added successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to add task: $error'),
        ),
      );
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
    final updatedTask = await context.push<Task>(
      '/tasks/edit',
      extra: task,
    );

    if (updatedTask == null || !mounted) return;

    try {
      await tasksActions.updateTask(updatedTask);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task updated successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update task: $error'),
        ),
      );
    }
  }

  // Mark a shared task as completed or incomplete.
  Future<void> toggleTask(Task task, bool value) async {
    try {
      await tasksActions.completeTask(task.id, value);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update task: $error'),
        ),
      );
    }
  }

  // Delete a shared task.
  Future<void> deleteTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: Text(
            'Are you sure you want to delete "${task.title}"?',
          ),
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
        const SnackBar(
          content: Text('Task deleted successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete task: $error'),
        ),
      );
    }
  }

  // Display an individual collaborative task.
  Widget buildTaskCard(Task task) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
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
                      color: task.isCompleted
                          ? Colors.grey
                          : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${task.category} • ${task.priority}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Due: ${task.dueDate.toLocal().toString().split(' ')[0]}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => editTask(task),
              icon: const Icon(
                Icons.edit_outlined,
                color: Color(0xFF002366),
              ),
            ),
            IconButton(
              onPressed: () => deleteTask(task),
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.redAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Display tasks belonging to this collaborative list.
  Widget buildTaskList() {
    return StreamBuilder<List<Task>>(
      stream: tasksActions.readCollaborativeTasks(widget.listId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load tasks.'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final tasks = snapshot.data ?? [];

        if (tasks.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No tasks yet.\nAdd a task to get started!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                  height: 1.5,
                ),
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
      stream: listActions.watchList(widget.listId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('List Details'),
            ),
            body: const Center(
              child: Text('Unable to load this list.'),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('List Details'),
            ),
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final collaborativeList = snapshot.data!;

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
            iconTheme: const IconThemeData(
              color: Colors.black,
            ),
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
                    TextButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Add Members'),
                    ),
                  ],
                ),

                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${collaborativeList.memberUids.length} people in this list',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Member names and invitations will be available '
                          'after the member profile and invitation features '
                          'are connected.',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}