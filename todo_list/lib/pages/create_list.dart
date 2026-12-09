import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:todo_list/service/list_actions.dart';

class CreateListPage extends StatefulWidget {
  const CreateListPage({super.key});

  @override
  State<CreateListPage> createState() => _CreateListPageState();
}

class _CreateListPageState extends State<CreateListPage> {
  // Handles collaborative list operations.
  final ListActions listActions = ListActions();

  // Controls the collaborative list name.
  final TextEditingController nameController = TextEditingController();

  // Prevents multiple submissions.
  bool isLoading = false;

  // Releases the text controller when this page is removed.
  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  // Validates and creates a collaborative list.
  Future<void> createList() async {
    final String listName = nameController.text.trim();

    // Checks whether the list name is empty.
    if (listName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a list name.'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // Creates the collaborative list in Firestore.
      await listActions.createList(listName);

      if (!mounted) return;

      // Returns to the Tasks page after successful creation.
      context.pop(true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to create list: $error'),
        ),
      );

      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      // APP BAR
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F9),
        elevation: 0,

        // Returns to the previous page.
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
          'Create List',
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
            // LIST NAME
            const Text(
              'List Name',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Accepts the collaborative list name.
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.sentences,
              enabled: !isLoading,
              decoration: InputDecoration(
                hintText: 'Enter list name',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'Create a shared space where you and your members '
              'can organize tasks together.',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF777777),
                height: 1.5,
              ),
            ),

            const SizedBox(height: 40),

            // CREATE LIST BUTTON
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : createList,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF002366),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'CREATE LIST',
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
}
