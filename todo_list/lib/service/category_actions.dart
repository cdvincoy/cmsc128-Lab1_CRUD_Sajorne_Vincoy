
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:todo_list/models/categories.dart';

class CategoryActions {
  final CollectionReference<Map<String, dynamic>>
      categoriesCollection =
      FirebaseFirestore.instance.collection('categories');

  // Get the current authenticated user's UID.
  String get _currentUid {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('User must be signed in.');
    }

    return user.uid;
  }

  // Default categories are added manually in Firebase Console.
  // Each default category must have isDefault: true.

  // Read shared default categories and the current user's
  // custom categories.
  Query<Map<String, dynamic>> _visibleCategoriesQuery(
    String uid,
  ) {
    return categoriesCollection.where(
      Filter.or(
        Filter('isDefault', isEqualTo: true),
        Filter('ownerUid', isEqualTo: uid),
      ),
    );
  }

  // Return Category objects with their document IDs.
  Stream<List<Category>> readCategories() {
    final uid = _currentUid;

    return _visibleCategoriesQuery(uid)
        .snapshots()
        .map((snapshot) {
      final categories = snapshot.docs
          .map(Category.fromDocument)
          .toList();

      categories.sort(
        (a, b) => a.name
            .toLowerCase()
            .compareTo(b.name.toLowerCase()),
      );

      return categories;
    });
  }

  // ADDED: Return category names for AddTaskPage's dropdown.
  Stream<List<String>> readCategoryNames() {
    return readCategories().map(
      (categories) => categories
          .map((category) => category.name)
          .toList(),
    );
  }

  // Create a custom category owned by the current user.
  Future<bool> createCategory(String name) async {
    final uid = _currentUid;
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      return false;
    }

    final snapshot =
        await _visibleCategoriesQuery(uid).get();

    final alreadyExists = snapshot.docs.any((doc) {
      final existingName =
          (doc.data()['name'] as String).trim();

      return existingName.toLowerCase() ==
          trimmedName.toLowerCase();
    });

    if (alreadyExists) {
      return false;
    }

    await categoriesCollection.add({
      'name': trimmedName,
      'ownerUid': uid,
      'isDefault': false,
    });

    return true;
  }

  // Update only the current user's custom category.
  // categoryId is the Firestore document ID.
  Future<bool> updateCategory(
    String categoryId,
    String newName,
  ) async {
    final uid = _currentUid;
    final trimmedName = newName.trim();

    if (trimmedName.isEmpty) {
      return false;
    }

    final docRef =
        categoriesCollection.doc(categoryId);

    try {
      final doc = await docRef.get();

      if (!doc.exists) {
        return false;
      }

      final data = doc.data()!;

      // Prevent editing default categories or
      // categories owned by another user.
      if (data['isDefault'] == true ||
          data['ownerUid'] != uid) {
        return false;
      }

      final snapshot =
          await _visibleCategoriesQuery(uid).get();

      final alreadyExists = snapshot.docs.any((otherDoc) {
        if (otherDoc.id == categoryId) {
          return false;
        }

        final existingName =
            (otherDoc.data()['name'] as String).trim();

        return existingName.toLowerCase() ==
            trimmedName.toLowerCase();
      });

      if (alreadyExists) {
        return false;
      }

      await docRef.update({
        'name': trimmedName,
      });

      return true;
    } on FirebaseException {
      return false;
    }
  }

  // Delete only the current user's custom category.
  // categoryId is the Firestore document ID.
  Future<bool> deleteCategory(String categoryId) async {
    final uid = _currentUid;

    final docRef =
        categoriesCollection.doc(categoryId);

    try {
      final doc = await docRef.get();

      if (!doc.exists) {
        return false;
      }

      final data = doc.data()!;

      // Prevent deleting default categories or
      // categories owned by another user.
      if (data['isDefault'] == true ||
          data['ownerUid'] != uid) {
        return false;
      }

      await docRef.delete();

      return true;
    } on FirebaseException {
      return false;
    }
  }
}
