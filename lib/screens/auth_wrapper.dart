import 'package:ai_story_generator/screens/home_screen.dart';
import 'package:ai_story_generator/screens/login_screen.dart';
import 'package:ai_story_generator/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          debugPrint("AuthWrapper: User logged in (UID: ${snapshot.data!.uid})");
          return const HomeScreen();
        } else {
          debugPrint("AuthWrapper: User not logged in.");
          return const LoginScreen();
        }
      },
    );
  }
}
