import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../home/home_page.dart';

class ChooseUsernamePage extends StatefulWidget {
  const ChooseUsernamePage({super.key});

  @override
  State<ChooseUsernamePage> createState() => _ChooseUsernamePageState();
}

class _ChooseUsernamePageState extends State<ChooseUsernamePage> {
  final TextEditingController _usernameController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  bool get _canContinue =>
      _usernameController.text.trim().length >= 3 && !_isLoading;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  String _normalizeUsername(String username) {
    return username.trim().toLowerCase();
  }

  Future<void> _continue() async {
    final username = _usernameController.text.trim();

    if (username.length < 3) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      User? firebaseUser = FirebaseAuth.instance.currentUser;

      firebaseUser ??= (await FirebaseAuth.instance.signInAnonymously()).user;

      if (firebaseUser == null) {
        throw Exception('No se pudo crear el usuario anónimo.');
      }

      final normalizedUsername = _normalizeUsername(username);
      final firestore = FirebaseFirestore.instance;

      final usernameRef =
      firestore.collection('usernames').doc(normalizedUsername);

      final userRef = firestore.collection('users').doc(firebaseUser.uid);

      await firestore.runTransaction((transaction) async {
        final usernameSnapshot = await transaction.get(usernameRef);

        if (usernameSnapshot.exists) {
          throw const UsernameAlreadyExistsException();
        }

        transaction.set(usernameRef, {
          'uid': firebaseUser!.uid,
          'username': username,
          'normalizedUsername': normalizedUsername,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(userRef, {
          'id': firebaseUser.uid,
          'username': username,
          'normalizedUsername': normalizedUsername,

          'avatar': 'owl',
          'avatarFrame': 'none',

          'points': 0,
          'weeklyPoints': 0,
          'monthlyPoints': 0,

          'streak': 0,
          'bestStreak': 0,

          'elo': 1000,
          'league': 'Bronce',

          'globalRank': 0,
          'friendsRank': 0,
          'friendsCount': 0,

          'gamesPlayed': 0,
          'correctAnswers': 0,
          'incorrectAnswers': 0,

          'challengesSent': 0,
          'challengesReceived': 0,
          'challengesWon': 0,
          'challengesLost': 0,

          'lastPlayedGameDay': null,
          'lastChallengeSentGameDay': null,

          'anonymous': true,

          'notificationsEnabled': false,
          'challengeNotificationsEnabled': true,
          'friendNotificationsEnabled': true,
          'streakNotificationsEnabled': true,

          'premium': false,

          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomePage(),
        ),
      );
    } on UsernameAlreadyExistsException {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Ese nombre ya está ocupado. Prueba con otro.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'No se pudo guardar el usuario. Inténtalo de nuevo.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              const Text(
                'Elige tu nombre',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Así aparecerás en rankings, amigos y desafíos diarios.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _usernameController,
                onChanged: (_) => setState(() {}),
                maxLength: 18,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                ),
                decoration: InputDecoration(
                  hintText: 'Ej. Esther',
                  hintStyle: const TextStyle(color: AppColors.textSecondary),
                  filled: true,
                  fillColor: const Color(0xFF161B22),
                  counterStyle: const TextStyle(color: AppColors.textSecondary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _canContinue ? _continue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF30363D),
                    disabledForegroundColor: AppColors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Continuar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class UsernameAlreadyExistsException implements Exception {
  const UsernameAlreadyExistsException();
}