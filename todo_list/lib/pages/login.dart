import 'package:flutter/material.dart';
import 'package:todo_list/theme/colors.dart';
import 'package:todo_list/service/auth_service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/router/app_router.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controllers store the login credentials entered by the user.
  final TextEditingController identifierController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  // Controls whether the password is visible or hidden.
  bool isPasswordVisible = false;

  // Display the forgot password dialog.
  void showForgotPassword() {
    final TextEditingController recoveryEmailController =
        TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Forgot Password?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: recoveryEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Enter email',
              hintText: 'you@example.com',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            // Close the dialog without sending a recovery link.
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),

            // Send a password recovery email through AuthService.
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mainButton,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final email = recoveryEmailController.text.trim();

                if (email.isEmpty) {
                  Fluttertoast.showToast(
                    msg: 'Please enter your email address.',
                    backgroundColor: Colors.red,
                    textColor: Colors.white,
                  );
                  return;
                }

                final success = await AuthService().resetPassword(
                  email: email,
                );

                if (!dialogContext.mounted) return;

                if (success) {
                  // Close the dialog after the recovery request succeeds.
                  Navigator.pop(dialogContext);

                  passwordController.clear();
                }
              },
              child: const Text('Send Recovery Link'),
            ),
          ],
        );
      },
    ).then((_) {
      // Release the recovery email controller after closing the dialog.
      recoveryEmailController.dispose();
    });
  }

  // Dispose controllers when the login page is removed.
  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      body: SafeArea(
        child: Column(
          children: [
            // Display the application logo.
            Expanded(
              flex: 4,
              child: Center(
                child: Image.asset(
                  'lib/assets/applogo.png',
                  width: 400,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // Login form section.
            Expanded(
              flex: 6,
              child: ClipPath(
                clipper: PannelClipper(),
                child: Container(
                  width: double.infinity,
                  color: AppColors.mainButton,

                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(32, 75, 32, 30),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Username or email input field.
                        const Text(
                          'Username or Email',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextField(
                          controller: identifierController,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF7F7F9),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 18,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(35),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(35),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(35),
                              borderSide: const BorderSide(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Password input field.
                        const Text(
                          'Password',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextField(
                          controller: passwordController,
                          obscureText: !isPasswordVisible,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF7F7F9),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 18,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(35),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(35),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(35),
                              borderSide: const BorderSide(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  isPasswordVisible = !isPasswordVisible;
                                });
                              },
                              icon: Icon(
                                isPasswordVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.mainButton,
                              ),
                            ),
                          ),
                        ),

                        // Navigate to the forgot password process.
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: showForgotPassword,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                                decorationColor: Colors.white,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 70),

                        // Authenticate the user through AuthService.
                        Center(
                          child: SizedBox(
                            width: 235,
                            height: 58,

                            child: ElevatedButton(
                              onPressed: () async {
                                final success = await AuthService().logIn(
                                  identifier:
                                      identifierController.text.trim(),
                                  password: passwordController.text,
                                );

                                if (!context.mounted) return;

                                // Navigate to the Tasks page after successful login.
                                // The router also handles authentication redirects.
                                if (success) {
                                  context.go(AppRoutes.tasks);
                                }
                              },

                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFFF7F7F9),
                                foregroundColor: AppColors.mainButton,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(35),
                                ),
                              ),

                              child: const Text(
                                'LOG IN',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Provide a link for users who do not have an account.
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              const Text(
                                "Don't have an account? ",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),

                              GestureDetector(
                                onTap: () {
                                  context.push(AppRoutes.signup);
                                },
                                child: const Text(
                                  'Sign Up',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
                                    decorationColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

// Custom clipper creates the curved top edge of the login panel.
class PannelClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    path.moveTo(0, 0);
    path.lineTo(0, 20);

    path.quadraticBezierTo(
      size.width / 2,
      110,
      size.width,
      20,
    );

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) {
    return false;
  }
}
