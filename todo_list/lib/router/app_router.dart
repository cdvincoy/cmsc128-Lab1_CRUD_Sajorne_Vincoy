import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'package:todo_list/models/task.dart';
import 'package:todo_list/pages/onboard.dart';
import 'package:todo_list/pages/login.dart';
import 'package:todo_list/pages/signup.dart';
import 'package:todo_list/pages/tasks.dart';
import 'package:todo_list/pages/add_task.dart';
import 'package:todo_list/pages/edit_task.dart';
import 'package:todo_list/pages/profile_page.dart';
import 'package:todo_list/pages/edit_profile.dart';
import 'package:todo_list/pages/create_list.dart';
import 'package:todo_list/pages/list_details.dart';

// AUTHENTICATION LISTENER
// Makes GoRouter re-check its redirect whenever Firebase Authentication detects a change in login state
class AuthRefresh extends ChangeNotifier {
  late final StreamSubscription _sub;

  // Listens to the Firebase authentication state stream
  AuthRefresh(Stream stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  // Stops listening when this object is disposed
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

// ROUTE PATH
// Stores the paths of the pages in one place

// This avoids repeatedly typing route strings throughout the app.
class AppRoutes {
  static const onboard = '/onboard';
  static const login = '/login';
  static const signup = '/signup';
  static const tasks = '/tasks';
  static const addTask = '/tasks/add';
  static const editTask = '/tasks/edit';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const createList = '/tasks/create-list';
  static const listDetails = '/tasks/lists/:listId';
}

// MAIN ROUTER CONFIGURATION
final appRouter = GoRouter(
  // The first page shown when the app starts
  initialLocation: AppRoutes.onboard,

  // Refreshes the router whenever Firebase authentication changes
  refreshListenable: AuthRefresh(
    FirebaseAuth.instance.authStateChanges()),

  // REDIRECT LOGIC
  // Determines which page the user should access based on login status
  redirect: (context, state) {
    // Checks whether a Firebase user is currently signed in
    final loggedIn = FirebaseAuth.instance.currentUser != null;

    // Gets the route the user is currently trying to accesss
    final loc = state.matchedLocation;

    // These pages can be accessed without logging in.
    final publicPage = loc == AppRoutes.onboard ||
        loc == AppRoutes.login ||
        loc == AppRoutes.signup;

    // If the user is not logged in and tries to access a private page, they are redirected to the onboarding page.
    if (!loggedIn && !publicPage) return AppRoutes.onboard;

    // If the user is logged in and tries to access a public page, they are redirected to the Tasks home page.
    if (loggedIn && publicPage) return AppRoutes.tasks;

    if (loc == AppRoutes.editTask && state.extra is! Task) {
      return AppRoutes.tasks;
    }

    return null;
  },

  // ROUTE DEFINITIONS
  // Connects each URL path to the page displayed by the app
  routes: [
    GoRoute(path: AppRoutes.onboard, builder: (c, s) => const OnboardPage()),
    GoRoute(path: AppRoutes.login, builder: (c, s) => const LoginPage()),
    GoRoute(path: AppRoutes.signup, builder: (c, s) => const SignUpPage()),
    GoRoute(path: AppRoutes.tasks, builder: (c, s) => const TasksPage()),
    GoRoute(path: AppRoutes.addTask, builder: (c, s) => const AddTaskPage()),
    GoRoute(
      path: AppRoutes.editTask,
      // Passes the selected Task object to the EditTaskPage
      builder: (c, s) => EditTaskPage(task: s.extra as Task), 
    ),
    GoRoute(path: AppRoutes.profile, builder: (c, s) => const ProfilePage()),
    GoRoute(path: AppRoutes.editProfile, builder: (c, s) => const EditProfilePage()),
    GoRoute(path: AppRoutes.createList, builder: (context, state) => const CreateListPage(),),
    GoRoute(
      path: AppRoutes.listDetails,
      builder: (context, state) {
        final listId = state.pathParameters['listId']!;
        return ListDetailsPage(key: ValueKey(listId), listId: listId);
      },
    ),
  ],
);
