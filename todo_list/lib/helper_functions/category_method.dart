import 'package:flutter/material.dart';

import 'package:todo_list/models/categories.dart';
import 'package:todo_list/service/category_actions.dart';

// CREATE CATEGORY
Future<String?> showCreateCategoryBox(
  BuildContext context,
  CategoryActions categoryActions,
) async {
  final controller = TextEditingController();

  final categoryName = await showDialog<String>(
    context: context,
    builder: (context) {
      String? errorMessage;

      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Create Category'),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Category name',
                errorText: errorMessage,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('CANCEL'),
              ),
              TextButton(
                onPressed: () async {
                  final name = controller.text.trim();

                  if (name.isEmpty) {
                    setState(() {
                      errorMessage = 'Category name cannot be empty.';
                    });
                    return;
                  }

                  final created =
                      await categoryActions.createCategory(name);

                  if (!context.mounted) return;

                  if (!created) {
                    setState(() {
                      errorMessage =
                          'Category already exists or could not be created.';
                    });
                    return;
                  }

                  Navigator.pop(context, name);
                },
                child: const Text('CREATE'),
              ),
            ],
          );
        },
      );
    },
  );

  controller.dispose();

  return categoryName;
}

// MANAGE CATEGORIES
Future<void> showManageCategoriesBox(
  BuildContext context,
  CategoryActions categoryActions,
) async {
  await showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Manage Categories'),
        content: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder<List<Category>>(
            // REFACTORED: Read Category objects so document IDs are available.
            stream: categoryActions.readCategories(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Unable to load categories.');
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final categories = snapshot.data ?? [];

              if (categories.isEmpty) {
                return const Text('No categories available.');
              }

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: categories.map((category) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(category.name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // EDIT CATEGORY
                          IconButton(
                            onPressed: () async {
                              await showEditCategoryBox(
                                context,
                                categoryActions,
                                category.id,
                                category.name,
                              );
                            },
                            icon: const Icon(
                              Icons.edit,
                              size: 20,
                            ),
                          ),

                          // DELETE CATEGORY
                          IconButton(
                            onPressed: () async {
                              await showDeleteCategoryBox(
                                context,
                                categoryActions,
                                category.id,
                                category.name,
                              );
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('CLOSE'),
          ),
        ],
      );
    },
  );
}

// EDIT CATEGORY
Future<void> showEditCategoryBox(
  BuildContext context,
  CategoryActions categoryActions,
  String categoryId,
  String currentName,
) async {
  final controller = TextEditingController(text: currentName);

  await showDialog<void>(
    context: context,
    builder: (context) {
      String? errorMessage;

      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Category'),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Category name',
                errorText: errorMessage,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('CANCEL'),
              ),
              TextButton(
                onPressed: () async {
                  final newName = controller.text.trim();

                  if (newName.isEmpty) {
                    setState(() {
                      errorMessage = 'Category name cannot be empty.';
                    });
                    return;
                  }

                  // REFACTORED: Pass the document ID, not the category name.
                  final updated = await categoryActions.updateCategory(
                    categoryId,
                    newName,
                  );

                  if (!context.mounted) return;

                  if (!updated) {
                    setState(() {
                      errorMessage =
                          'Category could not be updated. '
                          'It may already exist or be a default category.';
                    });
                    return;
                  }

                  Navigator.pop(context);
                },
                child: const Text('SAVE'),
              ),
            ],
          );
        },
      );
    },
  );

  controller.dispose();
}

// DELETE CATEGORY
Future<void> showDeleteCategoryBox(
  BuildContext context,
  CategoryActions categoryActions,
  String categoryId,
  String categoryName,
) async {
  final shouldDelete = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "$categoryName"?',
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
              style: TextStyle(
                color: Colors.red,
              ),
            ),
          ),
        ],
      );
    },
  );

  if (shouldDelete == true) {
    // REFACTORED: Pass the document ID, not the category name.
    final deleted = await categoryActions.deleteCategory(categoryId);

    if (!context.mounted) return;

    if (!deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Category could not be deleted. '
            'Default categories cannot be deleted.',
          ),
        ),
      );
    }
  }
}