import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:todo_list/theme/colors.dart';

class AuthService {
  // SIGN UP
  Future<bool> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final name = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    User? createdUser;

    try {
      final db = FirebaseFirestore.instance;

      // Check whether the username is already taken.
      final existingUsername =
          await db.collection('usernames').doc(name).get();

      if (existingUsername.exists) {
        Fluttertoast.showToast(
          msg: 'Username is already taken.',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.red,
          textColor: Colors.white,
          fontSize: 14.0,
        );
        return false;
      }

      // Check whether the email already has a lookup record.
      final existingEmail =
          await db.collection('emails').doc(normalizedEmail).get();

      if (existingEmail.exists) {
        Fluttertoast.showToast(
          msg: 'An account already exists with this email.',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.red,
          textColor: Colors.white,
          fontSize: 14.0,
        );
        return false;
      }

      // Create the Firebase Authentication account.
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      createdUser = credential.user!;
      final uid = createdUser.uid;

      // Save the profile and both lookup documents together.
      final batch = db.batch();

      batch.set(db.collection('users').doc(uid), {
        'username': name,
        'email': normalizedEmail,
      });

      batch.set(db.collection('usernames').doc(name), {
        'uid': uid,
        'email': normalizedEmail,
      });

      batch.set(db.collection('emails').doc(normalizedEmail), {
        'uid': uid,
        'username': name,
      });

      await batch.commit();

      Fluttertoast.showToast(
        msg: 'Account created successfully!',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.mainButton,
        textColor: Colors.white,
        fontSize: 14.0,
      );

      return true;
    } on FirebaseAuthException catch (e) {
      String message = 'Something went wrong.';

      if (e.code == 'weak-password' ||
          e.code == 'password-does-not-meet-requirements') {
        message =
            'Password must contain a capital letter, a number, and a special character.';
      } else if (e.code == 'email-already-in-use') {
        message = 'An account already exists with this email.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      }

      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
        fontSize: 14.0,
      );

      return false;
    } on FirebaseException catch (e) {
      debugPrint('Firestore error: ${e.code} - ${e.message}');

      // Remove the newly created Auth account if Firestore saving fails.
      await createdUser?.delete();

      Fluttertoast.showToast(
        msg: 'Username unavailable or save failed. Try again.',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
        fontSize: 14.0,
      );

      return false;
    } catch (e) {
      debugPrint('Sign-up error: $e');
      await createdUser?.delete();

      Fluttertoast.showToast(
        msg: 'Unable to create account. Please try again.',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
        fontSize: 14.0,
      );

      return false;
    }
  }

  // LOG IN
  Future<bool> logIn({
    required String identifier,
    required String password,
  }) async {
    try {
      String email = identifier.trim();

      // If the user entered a username, retrieve its linked email.
      if (!identifier.contains('@')) {
        final doc = await FirebaseFirestore.instance
            .collection('usernames')
            .doc(identifier.trim().toLowerCase())
            .get();

        if (!doc.exists) {
          Fluttertoast.showToast(
            msg: 'No account found with this username.',
            toastLength: Toast.LENGTH_SHORT,
            gravity: ToastGravity.BOTTOM,
            backgroundColor: Colors.red,
            textColor: Colors.white,
            fontSize: 14.0,
          );
          return false;
        }

        email = doc.data()!['email'];
      }

      // Firebase Authentication verifies the password.
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      Fluttertoast.showToast(
        msg: 'Login successful!',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.mainButton,
        textColor: Colors.white,
        fontSize: 14.0,
      );

      return true;
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed.';

      if (e.code == 'user-not-found') {
        message = 'No account found.';
      } else if (e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        message = 'Incorrect username/email or password.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      }

      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
        fontSize: 14.0,
      );

      return false;
    } catch (e) {
      debugPrint('Login error: $e');

      Fluttertoast.showToast(
        msg: 'Unable to log in. Please try again.',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
        fontSize: 14.0,
      );

      return false;
    }
  }

  // RESET PASSWORD
  Future<bool> resetPassword({
    required String email,
  }) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.trim(),
      );

      Fluttertoast.showToast(
        msg: 'Password recovery link sent to your email.',
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.mainButton,
        textColor: Colors.white,
      );

      return true;
    } on FirebaseAuthException catch (e) {
      String errorMessage;

      if (e.code == 'invalid-email') {
        errorMessage = 'Please enter a valid email address.';
      } else if (e.code == 'user-not-found') {
        errorMessage = 'No account found for that email.';
      } else {
        errorMessage = 'Unable to send recovery email. Please try again.';
      }

      Fluttertoast.showToast(
        msg: errorMessage,
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
      );

      return false;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Something went wrong. Please try again.',
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: const Color(0xFFFFE5E5),
        textColor: const Color(0xFFB00020),
      );

      return false;
    }
  }
}
