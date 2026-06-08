import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../home/home_page.dart';
import '../../core/widgets/character_message_card.dart';

class ChooseUsernamePage extends StatefulWidget {
  const ChooseUsernamePage({super.key});

  @override
  State<ChooseUsernamePage> createState() => _ChooseUsernamePageState();
}

class _ChooseUsernamePageState extends State<ChooseUsernamePage> {
  final TextEditingController _usernameController = TextEditingController();

  String _selectedAvatar = 'owl';
  bool _isLoading = false;
  String? _errorMessage;

  bool get _canContinue =>
      _usernameController.text.trim().length >= 3 && !_isLoading;

  static const List<_AvatarOption> _avatars = [
    _AvatarOption(id: 'owl', emoji: '🦉', name: 'Nova'),
    _AvatarOption(id: 'fox', emoji: '🦊', name: 'Mythos'),
    _AvatarOption(id: 'panda', emoji: '🐼', name: 'Panda'),
    _AvatarOption(id: 'wolf', emoji: '🐺', name: 'Lobo'),
    _AvatarOption(id: 'lion', emoji: '🦁', name: 'León'),
  ];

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

    if (username.length < 3) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      User? firebaseUser = FirebaseAuth.instance.currentUser;
      firebaseUser ??= (await FirebaseAuth.instance.signInAnonymously()).user;

      if (firebaseUser == null) {
        throw Exception('No se pudo crear el usuario.');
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
          'avatar': _selectedAvatar,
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
          'anonymous': firebaseUser.isAnonymous,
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
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            CharacterMessageCard(
              character: AppCharacter.nova,
              expression: AppCharacterExpression.thinking,
              message:
              'Elige tu nombre y avatar. Pronto competirás contra Mythos, tus amigos y miles de jugadores.',
            ),
            const SizedBox(height: 28),
            const Text(
              'Crea tu perfil',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Elige tu nombre y tu avatar. Así aparecerás en rankings, amigos y desafíos.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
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
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Elige avatar',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _avatars.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              itemBuilder: (context, index) {
                final avatar = _avatars[index];
                final selected = avatar.id == _selectedAvatar;

                return _AvatarCard(
                  avatar: avatar,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      _selectedAvatar = avatar.id;
                    });
                  },
                );
              },
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: _canContinue ? _continue : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF30363D),
                  disabledForegroundColor: AppColors.textSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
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
                  'ENTRAR AL RETO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _AvatarOption {
  final String id;
  final String emoji;
  final String name;

  const _AvatarOption({
    required this.id,
    required this.emoji,
    required this.name,
  });
}

class _AvatarCard extends StatelessWidget {
  final _AvatarOption avatar;
  final bool selected;
  final VoidCallback onTap;

  const _AvatarCard({
    required this.avatar,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? Colors.white : const Color(0xFF30363D),
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
            BoxShadow(
              color: AppColors.primary.withAlpha(90),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: selected ? 1.18 : 1,
              child: Text(
                avatar.emoji,
                style: const TextStyle(fontSize: 42),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              avatar.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class UsernameAlreadyExistsException implements Exception {
  const UsernameAlreadyExistsException();
}