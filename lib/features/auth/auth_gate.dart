import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../home/home_page.dart';
import '../onboarding/choose_username_page.dart';
import '../welcome/welcome_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<bool> _hasCompletedProfile(User user) async {
    final document = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!document.exists) {
      return false;
    }

    final data = document.data();

    if (data == null) {
      return false;
    }

    final username = data['username'];

    return username is String && username.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingPage();
        }

        final firebaseUser = authSnapshot.data;

        if (firebaseUser == null) {
          return const WelcomePage();
        }

        return FutureBuilder<bool>(
          future: _hasCompletedProfile(firebaseUser),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingPage();
            }

            if (profileSnapshot.hasError) {
              return const _ErrorPage();
            }

            final hasCompletedProfile = profileSnapshot.data ?? false;

            if (!hasCompletedProfile) {
              return const ChooseUsernamePage();
            }

            return const HomePage();
          },
        );
      },
    );
  }
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _ErrorPage extends StatelessWidget {
  const _ErrorPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No se pudo comprobar tu perfil. Inténtalo de nuevo.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
            ),
          ),
        ),
      ),
    );
  }
}