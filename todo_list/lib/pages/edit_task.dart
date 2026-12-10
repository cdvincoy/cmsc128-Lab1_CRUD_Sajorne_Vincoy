import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/models/task.dart';
import 'package:todo_list/service/category_actions.dart';
import 'package:todo_list/helper_functions/category_method.dart';

class EditTaskPage extends StatefulWidget {
  final Task task;

  const EditTaskPage({
    super.key,
    required this.task,
  });

  @override
  State<EditTaskPage> createState() => _EditTaskPageState();
}

class _EditTaskPageState extends State<EditTaskPage> {
  // Controller stores the task title.
  late TextEditingController titleController;

  // Handles category retrieval and management.
  final CategoryActions categoryActions = CategoryActions();

  // Store the values selected by the user.
  String? selectedCategory;
  String? selectedPriority;
  DateTime? selectedDueDate;
  TimeOfDay? selectedDueTime;

  @override
  void initState() {
    super.initState();

    // Retrieve the task passed from the Tasks page.
    final task = widget.task;

    // Populate the fields with the task's existing information.
    titleController = TextEditingController(text: task.title);

    selectedCategory = task.category;
    selectedPriority = task.priority;
    selectedDueDate = task.dueDate;
    selectedDueTime = TimeOfDay.fromDateTime(task.dueDate);
  }

  // Dispose the controller when the page is removed.
  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  // Allow the user to select a new due date.
  Future<void> selectDueDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        selectedDueDate = pickedDate;
      });
    }
  }

  // Allow the user to select a new due time.
  Future<void> selectDueTime() async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: selectedDueTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        selectedDueTime = pickedTime;
      });
    }
  }

  // Validate the fields and save the updated task.
  void saveChanges() {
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

    // Combine the selected date and time into one DateTime value.
    final DateTime finalDueDate = DateTime(
      selectedDueDate!.year,
      selectedDueDate!.month,
      selectedDueDate!.day,
      selectedDueTime!.hour,
      selectedDueTime!.minute,
    );

    final task = widget.task;

    // Preserve the original task ID and owner when editing.
    // This ensures the task remains associated with its original user.
    final Task updatedTask = Task(
      id: task.id,
      ownerUid: task.ownerUid,
      listId: task.listId,
      title: titleController.text.trim(),
      dueDate: finalDueDate,
      timeCreated: task.timeCreated,
      category: selectedCategory!,
      priority: selectedPriority!,
      isCompleted: task.isCompleted,
    );

    // Return the updated task to the Tasks page through GoRouter.
    context.pop(updatedTask);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      // App bar for the Edit Task page.
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F9),
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            // Return to the previous page without saving changes.
            context.pop();
          },
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.black,
          ),
        ),
        title: const Text(
          'Edit Task',
          style: TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // Form containing the editable task information.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Task title field.
            const Text(
              'Task',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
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

            // Category selection and category management.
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
                IconButton(
                  onPressed: () {
                    showManageCategoriesBox(context, categoryActions);
                  },
                  icon: const Icon(
                    Icons.settings_outlined,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: StreamBuilder<List<String>>(
                // Retrieve category names for the dropdown.
                stream: categoryActions.readCategoryNames(),
                builder: (context, snapshot) {
                  final categories = [...?snapshot.data];
                  final taskCategory = widget.task.category;
                  if (widget.task.listId != null &&
                      taskCategory.isNotEmpty &&
                      !categories.contains(taskCategory)) {
                    categories.add(taskCategory);
                  }

                  // Keep the selected category only if it still exists.
                  final currentCategory =
                      categories.contains(selectedCategory)
                          ? selectedCategory
                          : null;

                  return DropdownButtonFormField<String>(
                    initialValue: currentCategory,
                    decoration: const InputDecoration(
                      labelText: 'Select a category',
                    ),
                    items: [
                      ...categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }),
                      const DropdownMenuItem<String>(
                        value: '__create_category__',
                        child: Text('+ Add New Category'),
                      ),
                    ],
                    onChanged: (value) async {
                      // Open the category creation dialog when requested.
                      if (value == '__create_category__') {
                        final category = await showCreateCategoryBox(
                          context,
                          categoryActions,
                        );

                        if (category != null && mounted) {
                          setState(() {
                            selectedCategory = category;
                          });
                        }
                      } else {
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

            // Priority selection.
            const Text(
              'Priority',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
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

            // Due date selection.
            const Text(
              'Due Date',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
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

            // Due time selection.
            const Text(
              'Due Time',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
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

            // Save the updated task.
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF002366),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  'SAVE CHANGES',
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

  // Build a selectable priority button.
  Widget _priorityButton(String text) {
    final bool isSelected = selectedPriority == text;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedPriority = text;
          });
        },
        child: Container(
          height: 45,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF002366) : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
