import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'; // For debugPrint

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Stream to listen to authentication state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get the current user
  User? get currentUser => _auth.currentUser;

  // Sign up with email and password
  Future<String> signUpWithEmailPassword(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
      debugPrint('AuthService: Sign up successful for $email');
      return "success";
    } on FirebaseAuthException catch (e) {
      debugPrint('AuthService: Sign up error - ${e.message}');
      return e.message ?? "An unknown error occurred during sign up.";
    } catch (e) {
      debugPrint('AuthService: Sign up unexpected error - $e');
      return "An unexpected error occurred.";
    }
  }

  // Sign in with email and password
  Future<String> signInWithEmailPassword(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      debugPrint('AuthService: Sign in successful for $email');
      return "success";
    } on FirebaseAuthException catch (e) {
      debugPrint('AuthService: Sign in error - ${e.message}');
      return e.message ?? "An unknown error occurred during sign in.";
    } catch (e) {
      debugPrint('AuthService: Sign in unexpected error - $e');
      return "An unexpected error occurred.";
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      debugPrint('AuthService: User signed out.');
    } catch (e) {
      debugPrint('AuthService: Error signing out - $e');
      // Typically, sign out doesn't fail critically, but good to log.
    }
  }
}