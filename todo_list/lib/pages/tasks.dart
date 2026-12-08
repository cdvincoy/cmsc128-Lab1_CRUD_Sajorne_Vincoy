import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/router/app_router.dart';

import 'package:todo_list/service/tasks_actions.dart';
import 'package:todo_list/service/category_actions.dart';
import 'package:todo_list/models/task.dart';

import 'package:table_calendar/table_calendar.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  
  // Services responsible for communicating with Firestore
  final TasksActions tasksActions = TasksActions();
  final CategoryActions categoryActions = CategoryActions();

  // Controls whether the user sees the calendar or scheduled tasks
  bool showCalendar = false;

  // Calendar navigation and selection dates
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();

  // Add Task
  Future<void> openAddTaskPage() async {

    // Uses GoRouter to open the Add Task page
    // Waits for the newly created task to be returned
    final Task? newTask = await context.push<Task>(
      AppRoutes.addTask,
    );

    // If a task was returned, save it through the Firestore service
    if (newTask != null) {
      await tasksActions.createTask(newTask);
    }
  }

  // Edit Task
  Future<void> editTask(Task task) async {

    // Opens the Edit Task page using the centralized router
    // The selected Task object is passed using the extra parameter
    final Task? updatedTask = await context.push<Task>(
      AppRoutes.editTask,
      extra: task,
    );

    // If the Edit Task page returns an updated task, save the changes through the Firestore service
    if (updatedTask != null) {
      await tasksActions.updateTask(updatedTask);
    }
  }

  // Delete Task
  Future<void> deleteTask(Task task) async {

    // Keep a copy of the task so it can be restored if the user chooses the Undo action
    final Task deletedTask = task;

    // Ask the user to confirm before deleting
    final confirmDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: const Text(
            'Are you sure you want to delete this task?',
          ),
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
              child: const Text(
                'DELETE',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    // Stop if the user cancels the deletion
    if (confirmDelete != true) {
      return;
    }

    // Requests deletion through the Firestore service
    // Firestore Security Rules must verify that the current
    // user owns this task before allowing deletion
    await tasksActions.deleteTask(deletedTask.id);

    if (!mounted) return;

    // Shows confirmation and provides an Undo action
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Task deleted'),
        duration: const Duration(seconds: 5),
        persist: false,
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {

            // Restores the deleted task through the service
            // Backend rules must also protect this write
            await tasksActions.undoDelete(deletedTask);
          },
        ),
      ),
    );
  }

  // Complete Task
  Future<void> completedTask(Task task, bool isCompleted) async {

    // Updates the completion status through Firestore
    // The backend must verify ownership before accepting the update
    await tasksActions.completeTask(task.id, isCompleted);
  }


  // Build UI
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

          // Opens the Profile page through GoRouter
          IconButton(
            onPressed: () {
              context.push(AppRoutes.profile);
            },
            icon: const Icon(
              Icons.more_vert,
              color: Colors.black,
            ),
          ),
        ],
      ),

      // Main Body
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            const SizedBox(height: 20),

            const Text(
              'My Tasks',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [

                // Scheduled tab
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        showCalendar = false;
                      });
                    },

                    child: Container(
                      height: 45,

                      decoration: BoxDecoration(
                        color: !showCalendar
                            ? const Color(0xFF002366)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),

                      child: Center(
                        child: Text(
                          'Scheduled',
                          style: TextStyle(
                            color: !showCalendar
                                ? Colors.white
                                : const Color(0xFF555555),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Calendar tab
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        showCalendar = true;
                      });
                    },

                    child: Container(
                      height: 45,

                      decoration: BoxDecoration(
                        color: showCalendar
                            ? const Color(0xFF002366)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),

                      child: Center(
                        child: Text(
                          'Calendar',
                          style: TextStyle(
                            color: showCalendar
                                ? Colors.white
                                : const Color(0xFF555555),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),


            // Task Stream
            Expanded(
              child: StreamBuilder<List<Task>>(

                // Requests tasks from the Firestore service.
                stream: tasksActions.readTasks(),

                builder: (context, snapshot) {

                  // Display loading indicator while fetching tasks
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Text('Loading your tasks...'),
                    );
                  }

                  // Display an error if Firestore rejects the request
                  // or another stream error occurs
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Error loading tasks'),
                    );
                  }

                  // Get the retrieved tasks
                  final tasks = snapshot.data ?? [];

                  // Separate unfinished and completed tasks
                  final activeTasks = tasks
                      .where((task) => !task.isCompleted)
                      .toList();

                  final completedTasks = tasks
                      .where((task) => task.isCompleted)
                      .toList();

                  // Calendar View
                  if (showCalendar) {
                    return ListView(
                      padding: const EdgeInsets.only(bottom: 100),

                      children: [

                        TableCalendar(
                          firstDay: DateTime.utc(2020, 1, 1),
                          lastDay: DateTime.utc(2030, 12, 31),

                          focusedDay: focusedDay,
                          rowHeight: 35,

                          // Highlights the selected calendar date
                          selectedDayPredicate: (day) {
                            return isSameDay(selectedDay, day);
                          },

                          // Updates the selected and focused dates
                          onDaySelected: (selected, focused) {
                            setState(() {
                              selectedDay = selected;
                              focusedDay = focused;
                            });
                          },

                          // Shows tasks with due dates on each day
                          eventLoader: (day) {
                            return tasks.where((task) {
                              return isSameDay(task.dueDate, day);
                            }).toList();
                          },
                        ),

                        const SizedBox(height: 16),

                        Text(
                          'Tasks for ${selectedDay.month}/${selectedDay.day}/${selectedDay.year}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Displays tasks scheduled for the selected date
                        ...tasks.where((task) {
                          return isSameDay(task.dueDate, selectedDay);
                        }).map((task) {

                          return ListTile(
                            title: Text(task.title),

                            subtitle: Text(
                              '${task.category} • ${task.priority}\n'
                              '${TimeOfDay.fromDateTime(task.dueDate).format(context)}',
                            ),

                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [

                                // Edit selected task
                                IconButton(
                                  onPressed: () => editTask(task),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Color(0xFF002366),
                                  ),
                                ),

                                // Delete selected task
                                IconButton(
                                  onPressed: () => deleteTask(task),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  }

                  // Empty Task View
                  if (tasks.isEmpty) {
                    return const Center(
                      child: Text(
                        'No tasks yet.\nAdd a task to get started!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF777777),
                          height: 1.5,
                        ),
                      ),
                    );
                  }

                  // Scheduled Task View
                  return ListView(
                    children: [

                      // Display unfinished tasks
                      ...activeTasks.map((task) {

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),

                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),

                          child: Row(
                            children: [

                              // Checkbox for completing a task
                              Checkbox(
                                value: task.isCompleted,
                                onChanged: (value) {
                                  completedTask(task, value ?? false);
                                },
                              ),

                              const SizedBox(width: 8),

                              // Task details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [

                                    Text(
                                      task.title,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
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

                              // Edit task
                              IconButton(
                                onPressed: () => editTask(task),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Color(0xFF002366),
                                ),
                                tooltip: 'Edit task',
                              ),

                              // Delete task
                              IconButton(
                                onPressed: () => deleteTask(task),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                tooltip: 'Delete task',
                              ),
                            ],
                          ),
                        );
                      }),

                      // Completed Tasks
                      if (completedTasks.isNotEmpty) ...[

                        const SizedBox(height: 20),

                        const Text(
                          'Tasks Done',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Displays completed tasks
                        ...completedTasks.map((task) {

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),

                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),

                            child: Row(
                              children: [

                                // Checkbox for changing completion status
                                Checkbox(
                                  value: task.isCompleted,
                                  onChanged: (value) {
                                    completedTask(task, value ?? false);
                                  },
                                ),

                                const SizedBox(width: 8),

                                // Task details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [

                                      Text(
                                        task.title,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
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

                                // Edit task
                                IconButton(
                                  onPressed: () => editTask(task),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Color(0xFF002366),
                                  ),
                                  tooltip: 'Edit task',
                                ),

                                // Delete task
                                IconButton(
                                  onPressed: () => deleteTask(task),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Delete task',
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // Add Task Button
      floatingActionButton: FloatingActionButton(
        // Opens the Add Task page through GoRouter.
        onPressed: openAddTaskPage,

        backgroundColor: const Color(0xFF002366),

        child: const Icon(
          Icons.add,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }
}
