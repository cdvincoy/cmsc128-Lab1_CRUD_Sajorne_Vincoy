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

// Makes the router re-check redirects whenever auth state changes.
class AuthRefresh extends ChangeNotifier {
  late final StreamSubscription _sub;
  AuthRefresh(Stream stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

class AppRoutes {
  static const onboard = '/onboard';
  static const login = '/login';
  static const signup = '/signup';
  static const tasks = '/tasks';
  static const addTask = '/tasks/add';
  static const editTask = '/tasks/edit';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
}

final appRouter = GoRouter(
  initialLocation: AppRoutes.onboard,
  refreshListenable: AuthRefresh(FirebaseAuth.instance.authStateChanges()),
  redirect: (context, state) {
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    final loc = state.matchedLocation;
    final publicPage = loc == AppRoutes.onboard ||
        loc == AppRoutes.login ||
        loc == AppRoutes.signup;

    if (!loggedIn && !publicPage) return AppRoutes.onboard;
    if (loggedIn && publicPage) return AppRoutes.tasks;
    return null;
  },
  routes: [
    GoRoute(path: AppRoutes.onboard, builder: (c, s) => const OnboardPage()),
    GoRoute(path: AppRoutes.login, builder: (c, s) => const LoginPage()),
    GoRoute(path: AppRoutes.signup, builder: (c, s) => const SignUpPage()),
    GoRoute(path: AppRoutes.tasks, builder: (c, s) => const TasksPage()),
    GoRoute(path: AppRoutes.addTask, builder: (c, s) => const AddTaskPage()),
    GoRoute(
      path: AppRoutes.editTask,
      builder: (c, s) => EditTaskPage(task: s.extra as Task), // adjust to your model
    ),
    GoRoute(path: AppRoutes.profile, builder: (c, s) => const ProfilePage()),
    GoRoute(path: AppRoutes.editProfile, builder: (c, s) => const EditProfilePage()),
  ],
);