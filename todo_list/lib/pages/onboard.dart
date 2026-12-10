import 'package:flutter/material.dart';
import 'package:todo_list/theme/colors.dart';
import 'package:todo_list/router/app_router.dart';
import 'package:go_router/go_router.dart';

class OnboardPage extends StatelessWidget {
  const OnboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      body: SizedBox(
        width: double.infinity,

        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 24,
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(flex: 1),

                // Display the application logo.
                Image.asset(
                  'lib/assets/applogo.png',
                  width: 400,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 1),

                // Display the application's tagline.
                const Text(
                  'Set priority. Get things done.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accentColor,
                    height: 1.4,
                  ),
                ),

                const Spacer(flex: 3),

                Column(
                  children: [
                    // Navigate to the Sign Up page.
                    SizedBox(
                      width: 235,
                      height: 55,

                      child: ElevatedButton(
                        onPressed: () {
                          context.pushReplacement(AppRoutes.signup);
                        },

                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mainButton,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(35),
                          ),
                        ),

                        child: const Text(
                          'SIGN UP',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Navigate to the Login page.
                    SizedBox(
                      width: 235,
                      height: 55,

                      child: OutlinedButton(
                        onPressed: () {
                          context.pushReplacement(AppRoutes.login);
                        },

                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.mainButton,
                          elevation: 0,
                          side: BorderSide(
                            color: AppColors.mainButton,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(35),
                          ),
                        ),

                        child: const Text(
                          'LOG IN',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
