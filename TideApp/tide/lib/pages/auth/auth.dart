import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tide/pages/auth/login.dart';
import 'package:tide/pages/dash/dash.dart';


class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        // signed in -> HomeScreen, signed out -> LoginPage
        return snap.hasData ? const HomeScreen() : const LoginPage();
      },
    );
  }
}
