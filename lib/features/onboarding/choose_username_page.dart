import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/sounds/app_sound_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_section_title.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/character_message_card.dart';
import '../home/home_page.dart';

class ChooseUsernamePage extends StatefulWidget {
  const ChooseUsernamePage({super.key});

  @override
  State<ChooseUsernamePage> createState() => _ChooseUsernamePageState();
}

class _ChooseUsernamePageState extends State<ChooseUsernamePage> {
  final TextEditingController _usernameController = TextEditingController();

  String _selectedAvatar = 'owl';
  bool _isLoading = false;

  bool get _canContinue {
    final username = _usernameController.text.trim();
    return _isValidUsername(username) && !_isLoading;
  }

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

  bool _isValidUsername(String username) {
    return RegExp(r'^[a-zA-Z0-9_]{3,18}$').hasMatch(username);
  }

  String _normalizeUsername(String username) {
    return username.trim().toLowerCase();
  }

  Future<void> _continue() async {
    final username = _usernameController.text.trim();

    if (!_isValidUsername(username)) {
      AppSnackBar.show(
        context,
        title: 'Nombre no válido',
        message: 'Usa entre 3 y 18 caracteres: letras, números o guion bajo.',
        type: AppSnackBarType.warning,
      );
      return;
    }

    setState(() {
      _isLoading = true;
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

      await AppSoundService.playSuccess();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomePage(),
        ),
      );
    } on UsernameAlreadyExistsException {
      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'Nombre ocupado',
        message: 'Ese nombre ya está elegido. Prueba con otro.',
        type: AppSnackBarType.warning,
      );
    } catch (e) {
      debugPrint('CREATE PROFILE ERROR: $e');

      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'No se pudo crear tu perfil',
        message: 'Revisa tu conexión e inténtalo de nuevo.',
        type: AppSnackBarType.error,
      );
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
    final username = _usernameController.text.trim();
    final hasText = username.isNotEmpty;
    final isValid = _isValidUsername(username);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 18),
            const CharacterMessageCard(
              character: AppCharacter.nova,
              expression: AppCharacterExpression.thinking,
              message:
              'Crea tu identidad. Este será tu nombre en rankings, amigos y desafíos.',
            ),
            const SizedBox(height: 28),
            const Text(
              'Crea tu perfil',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Elige un nombre corto y un avatar. Luego empezarás tu primer reto diario.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            AppCard(
              padding: const EdgeInsets.all(18),
              type: hasText && !isValid
                  ? AppCardType.warning
                  : AppCardType.normal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nombre de jugador',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _usernameController,
                    onChanged: (_) => setState(() {}),
                    maxLength: 18,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ej. Carlos77',
                      hintStyle:
                      const TextStyle(color: AppColors.textSecondary),
                      counterStyle:
                      const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: const Color(0xFF0D1117),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: hasText
                          ? Icon(
                        isValid
                            ? Icons.check_circle_rounded
                            : Icons.error_rounded,
                        color: isValid
                            ? AppColors.primary
                            : Colors.orangeAccent,
                      )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasText && !isValid
                        ? 'Usa letras, números o guion bajo. Mínimo 3 caracteres.'
                        : 'Así aparecerás en rankings, amigos y desafíos.',
                    style: TextStyle(
                      color: hasText && !isValid
                          ? Colors.orangeAccent
                          : AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const AppSectionTitle(
              title: 'Elige avatar',
              subtitle: 'Podrás cambiarlo más adelante.',
            ),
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
                  onTap: () async {
                    await AppSoundService.playTap();

                    setState(() {
                      _selectedAvatar = avatar.id;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 30),
            AppButton(
              text: 'ENTRAR AL RETO',
              onTap: _continue,
              enabled: _canContinue,
              isLoading: _isLoading,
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
    return AnimatedScale(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      scale: selected ? 1.03 : 1,
      child: InkWell(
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
      ),
    );
  }
}

class UsernameAlreadyExistsException implements Exception {
  const UsernameAlreadyExistsException();
}