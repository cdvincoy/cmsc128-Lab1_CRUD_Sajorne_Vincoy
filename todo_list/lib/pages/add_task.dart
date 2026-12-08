
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import 'package:todo_list/models/task.dart';
import 'package:todo_list/service/category_actions.dart';
import 'package:todo_list/helper_functions/category_method.dart';

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {

  // Handles category-related Firestore operations
  final CategoryActions categoryActions = CategoryActions();

  // Controls and stores the task title entered by the user
  final TextEditingController titleController = TextEditingController();

  // Stores the values selected in the task form
  String? selectedCategory;
  String? selectedPriority;
  DateTime? selectedDueDate;
  TimeOfDay? selectedDueTime;

  // Releases the text controller when this page is removed.
  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  // Selects the task's due date using Flutter's date picker.
  Future<void> selectDueDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    // Updates the selected date if the user chooses one.
    if (pickedDate != null) {
      setState(() {
        selectedDueDate = pickedDate;
      });
    }
  }

  // Selects the task's due time using Flutter's time picker.
  Future<void> selectDueTime() async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    // Updates the selected time if the user chooses one.
    if (pickedTime != null) {
      setState(() {
        selectedDueTime = pickedTime;
      });
    }
  }

  // Validates the form and prepares a new task.
  void addTask() {

    // Gets the currently authenticated Firebase user.
    final user = FirebaseAuth.instance.currentUser;

    // Prevents users who are not logged in from creating tasks.
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in before creating a task.'),
        ),
      );

      return;
    }

    // Checks whether all required task information is provided.
    if (titleController.text.trim().isEmpty ||
        selectedCategory == null ||
        selectedPriority == null ||
        selectedDueDate == null ||
        selectedDueTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all required fields.'),
        ),
      );

      return;
    }

    // Combines the selected date and time into one DateTime value.
    final DateTime finalDueDate = DateTime(
      selectedDueDate!.year,
      selectedDueDate!.month,
      selectedDueDate!.day,
      selectedDueTime!.hour,
      selectedDueTime!.minute,
    );

    // Creates a Task object using the information entered by the user.
    final Task newTask = Task(
      id: '',

      // Assigns the task to the currently authenticated Firebase user.
      // This UID identifies the owner of the task.
      // ownerUid matches request.auth.uid before accepting the write.
      ownerUid: user.uid,

      title: titleController.text.trim(),
      dueDate: finalDueDate,
      timeCreated: DateTime.now(),
      category: selectedCategory!,
      priority: selectedPriority!,
      isCompleted: false,
    );

    // Returns the newly created Task object to TasksPage.
    // TasksPage will pass it to TasksActions for Firestore creation.
    // GoRouter supports returning values through context.pop().
    context.pop(newTask);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      // APP BAR
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F9),
        elevation: 0,

        // Returns to the previous page using GoRouter.
        leading: IconButton(
          onPressed: () {
            context.pop();
          },

          icon: const Icon(
            Icons.arrow_back,
            color: Colors.black,
          ),
        ),

        title: const Text(
          'Add Task',
          style: TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // FORM
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            // TASK TITLE
            const Text(
              'Task',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Accepts the task title from the user.
            TextField(
              controller: titleController,

              decoration: InputDecoration(
                hintText: 'Enter task',
                filled: true,
                fillColor: Colors.white,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // CATEGORY
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                const Text(
                  'Category',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                // Opens the category management dialog.
                IconButton(
                  onPressed: () {
                    showManageCategoriesBox(
                      context,
                      categoryActions,
                    );
                  },

                  icon: const Icon(
                    Icons.settings_outlined,
                    size: 20,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Displays categories retrieved from Firestore.
            Container(
              width: double.infinity,

              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),

              child: StreamBuilder<List<String>>(
                stream: categoryActions.readCategoryNames(),

                builder: (context, snapshot) {
                  final categories = snapshot.data ?? [];

                  return DropdownButtonFormField<String>(
                    initialValue: selectedCategory,

                    decoration: const InputDecoration(
                      labelText: 'Select a category',
                    ),

                    items: [
                      ...categories.map(
                        (category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          );
                        },
                      ),

                      // Allows the user to create a new category.
                      const DropdownMenuItem<String>(
                        value: '__create_category__',
                        child: Text('+ Add New Category'),
                      ),
                    ],

                    onChanged: (value) async {

                      // Opens the create-category dialog.
                      if (value == '__create_category__') {
                        final category = await showCreateCategoryBox(
                          context,
                          categoryActions,
                        );

                        // Updates the selected category if one was created.
                        if (category != null && mounted) {
                          setState(() {
                            selectedCategory = category;
                          });
                        }
                      } else {
                        // Stores the category selected by the user.
                        setState(() {
                          selectedCategory = value;
                        });
                      }
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // PRIORITY
            const Text(
              'Priority',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Displays the available priority levels.
            Row(
              children: [
                _priorityButton('High'),

                const SizedBox(width: 8),

                _priorityButton('Medium'),

                const SizedBox(width: 8),

                _priorityButton('Low'),
              ],
            ),

            const SizedBox(height: 24),

            // DUE DATE
            const Text(
              'Due Date',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Opens the date picker when tapped.
            GestureDetector(
              onTap: selectDueDate,

              child: Container(
                width: double.infinity,

                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    // Shows the selected date or a placeholder.
                    Text(
                      selectedDueDate == null
                          ? 'Select a date'
                          : '${selectedDueDate!.month}/'
                            '${selectedDueDate!.day}/'
                            '${selectedDueDate!.year}',

                      style: TextStyle(
                        color: selectedDueDate == null
                            ? const Color(0xFF777777)
                            : Colors.black,
                      ),
                    ),

                    const Icon(
                      Icons.calendar_today,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // DUE TIME
            const Text(
              'Due Time',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Opens the time picker when tapped.
            GestureDetector(
              onTap: selectDueTime,

              child: Container(
                width: double.infinity,

                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    // Shows the selected time or a placeholder.
                    Text(
                      selectedDueTime == null
                          ? 'Select a time'
                          : selectedDueTime!.format(context),

                      style: TextStyle(
                        color: selectedDueTime == null
                            ? const Color(0xFF777777)
                            : Colors.black,
                      ),
                    ),

                    const Icon(
                      Icons.access_time,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),

            // ADD TASK BUTTON
            SizedBox(
              width: double.infinity,
              height: 55,

              child: ElevatedButton(
                // Validates the form and prepares the task.
                onPressed: addTask,

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF002366),
                  foregroundColor: Colors.white,
                  elevation: 0,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),

                child: const Text(
                  'ADD TASK',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Builds a selectable priority button.
  Widget _priorityButton(String text) {

    // Checks whether this priority is currently selected.
    final bool isSelected = selectedPriority == text;

    return Expanded(
      child: GestureDetector(
        onTap: () {

          // Updates the selected priority.
          setState(() {
            selectedPriority = text;
          });
        },

        child: Container(
          height: 45,

          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF002366)
                : Colors.white,

            borderRadius: BorderRadius.circular(12),
          ),

          child: Center(
            child: Text(
              text,

              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : Colors.black,

                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
