import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  // Controllers hold the values entered in the profile fields.
  final TextEditingController usernameController =
      TextEditingController();

  final TextEditingController emailController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  // Track loading, saving, and password visibility states.
  bool isLoading = true;
  bool isSaving = false;
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }



  // Synchronize the email after Firebase confirms the change.
  Future<void> syncVerifiedEmail(User user) async {
    await user.reload();

    final refreshedUser = FirebaseAuth.instance.currentUser;
    if (refreshedUser == null || refreshedUser.email == null) return;

    final newEmail = refreshedUser.email!.trim().toLowerCase();
    final db = FirebaseFirestore.instance;

    final userRef = db.collection('users').doc(refreshedUser.uid);
    final userDoc = await userRef.get();

    if (!userDoc.exists) return;

    final data = userDoc.data()!;
    final oldEmail = (data['email'] ?? '').toString().toLowerCase();
    final username = (data['username'] ?? '').toString();

    if (oldEmail == newEmail) return;

    // Check whether the new email lookup belongs to another account.
    final newEmailDoc =
        await db.collection('emails').doc(newEmail).get();

    if (newEmailDoc.exists &&
        newEmailDoc.data()?['uid'] != refreshedUser.uid) {
      throw StateError('This email is already linked to another account.');
    }

    final batch = db.batch();

    if (oldEmail.isNotEmpty) {
      batch.delete(db.collection('emails').doc(oldEmail));
    }

    batch.set(db.collection('emails').doc(newEmail), {
      'uid': refreshedUser.uid,
      'username': username,
    });

    batch.set(db.collection('usernames').doc(username), {
      'uid': refreshedUser.uid,
      'email': newEmail,
    });

    batch.update(userRef, {
      'email': newEmail,
    });

    await batch.commit();
  }



  // Load the currently authenticated user's profile from Firestore.
  Future<void> loadProfile() async {
    var user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      // Check whether the user has verified a pending email change.
      await syncVerifiedEmail(user);

      user = FirebaseAuth.instance.currentUser;

      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();

      final data = document.data();

      if (!mounted) return;

      usernameController.text = data?['username'] ?? '';
      emailController.text = data?['email'] ?? user.email ?? '';
    } catch (e) {
      debugPrint('Load profile error: $e');

      Fluttertoast.showToast(
        msg: 'Unable to load profile. Please try again.',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }


  // Dispose controllers when the page is removed.
  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }


  // Validate and save the user's updated profile information.
  Future<void> saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final username = usernameController.text.trim().toLowerCase();
    final email = emailController.text.trim();
    final newPassword = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (newPassword.isNotEmpty && newPassword != confirmPassword) {
      Fluttertoast.showToast(
        msg: 'Passwords do not match.',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return;
    }

    if (username.isEmpty || email.isEmpty) {
      Fluttertoast.showToast(
        msg: 'Username and email are required.',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return;
    }

    if (newPassword.isNotEmpty && newPassword.length < 6) {
      Fluttertoast.showToast(
        msg: 'Password must be at least 6 characters.',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final db = FirebaseFirestore.instance;

      // Retrieve the current username from the user's profile.
      final userRef = db.collection('users').doc(user.uid);
      final userDoc = await userRef.get();

      if (!userDoc.exists) {
        throw StateError('User profile does not exist.');
      }

      final oldUsername =
          (userDoc.data()?['username'] ?? '').toString().toLowerCase();

      // Check whether the requested username is already taken.
      final usernameDoc =
          await db.collection('usernames').doc(username).get();

      if (usernameDoc.exists &&
          usernameDoc.data()?['uid'] != user.uid) {
        Fluttertoast.showToast(
          msg: 'Username is already taken.',
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );

        if (mounted) {
          setState(() {
            isSaving = false;
          });
        }

        return;
      }

      // Request verification if the email address is changing.
      final emailChanged =
          email.toLowerCase() != (user.email ?? '').toLowerCase();

      if (emailChanged) {
        await user.verifyBeforeUpdateEmail(email);
      }

      // Update username records together.
      if (username != oldUsername) {
        final batch = db.batch();

        if (oldUsername.isNotEmpty) {
          batch.delete(
            db.collection('usernames').doc(oldUsername),
          );
        }

        batch.set(
          db.collection('usernames').doc(username),
          {
            'uid': user.uid,
            'email': (user.email ?? '').trim().toLowerCase(),
          },
        );

        batch.update(userRef, {
          'username': username,
        });

        batch.set(db.collection('memberNames').doc(user.uid), {
          'username': username,
        });

        // Keep the email lookup synchronized with the new username
        final currentEmail = (user.email ?? '').trim().toLowerCase();

        batch.set (
          db.collection('emails').doc(currentEmail),
          {
            'uid': user.uid,
            'username': username,
          },
          SetOptions(merge:true),
        );
        await batch.commit();
      }

      // Update the password only when the user entered a new one.
      if (newPassword.isNotEmpty) {
        await user.updatePassword(newPassword);
      }

      Fluttertoast.showToast(
        msg: emailChanged
            ? 'Profile updated. Please verify your new email.'
            : 'Profile updated successfully!',
        backgroundColor: const Color(0xFF002366),
        textColor: Colors.white,
      );

      if (!mounted) return;

      context.pop();
    } on FirebaseAuthException catch (e) {
      String message = 'Unable to update profile.';

      if (e.code == 'requires-recent-login') {
        message =
            'Please log out and log in again before changing your email or password.';
      } else if (e.code == 'email-already-in-use') {
        message = 'That email is already being used by another account.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      } else if (e.code == 'weak-password') {
        message = 'The new password is too weak.';
      }

      Fluttertoast.showToast(
        msg: message,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    } catch (e) {
      debugPrint('Save profile error: $e');

      Fluttertoast.showToast(
        msg: 'Unable to update profile. Please try again.',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }

    if (mounted) {
      setState(() {
        isSaving = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    // Show a loading indicator while the profile is being retrieved.
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF7F7F9),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F9),
        elevation: 0,
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Colors.black,
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),

        child: Column(
          children: [
            const SizedBox(height: 30),

            // Display the user's profile picture placeholder.
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                const CircleAvatar(
                  radius: 55,
                  backgroundColor: Color(0xFF002366),
                  child: Icon(
                    Icons.person,
                    size: 60,
                    color: Colors.white,
                  ),
                ),

                // Profile picture upload is not implemented yet.
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: () {
                      Fluttertoast.showToast(
                        msg: 'Profile picture upload coming soon.',
                      );
                    },
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      color: Color(0xFF002366),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // Username field.
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Username',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: usernameController,
              decoration: InputDecoration(
                hintText: 'Enter your username',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Email field.
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Email',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Enter your email',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // New password field.
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'New Password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: passwordController,
              obscureText: !isPasswordVisible,
              decoration: InputDecoration(
                hintText: 'Leave blank to keep current password',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      isPasswordVisible = !isPasswordVisible;
                    });
                  },
                  icon: Icon(
                    isPasswordVisible
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Confirm password field.
            TextField(
              controller: confirmPasswordController,
              obscureText: !isConfirmPasswordVisible,
              decoration: InputDecoration(
                hintText: 'Confirm new password',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      isConfirmPasswordVisible =
                          !isConfirmPasswordVisible;
                    });
                  },
                  icon: Icon(
                    isConfirmPasswordVisible
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Save the updated profile information.
            SizedBox(
              width: double.infinity,
              height: 50,

              child: ElevatedButton(
                onPressed: isSaving ? null : saveProfile,

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF002366),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),

                child: isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 15),

            // Return to the previous page without saving changes.
            SizedBox(
              width: double.infinity,
              height: 50,

              child: TextButton(
                onPressed: isSaving
                    ? null
                    : () {
                        context.pop();
                      },

                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF777777),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
