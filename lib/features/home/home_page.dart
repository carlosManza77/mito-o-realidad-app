import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/game_day/game_day_service.dart';
import '../../core/theme/app_colors.dart';
import '../daily_game/daily_game_page.dart';
import '../friends/friends_page.dart';
import '../profile/models/user_profile_model.dart';
import '../profile/profile_page.dart';
import '../ranking/ranking_page.dart';
import '../results/results_page.dart';

import '../notifications/app_notification_service.dart';
import '../notifications/widgets/notification_bell.dart';
import '../../core/avatars/app_avatar.dart';
import '../../core/widgets/character_message_card.dart';

import '../../core/sounds/app_sound_service.dart';
import '../../core/widgets/animated_game_button.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GameDayService _gameDayService = const GameDayService();
  final AppNotificationService _notificationService =
  const AppNotificationService();

  Future<_HomeData> _loadHomeData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final userDocument = await userRef.get();
    final profile = UserProfileModel.fromFirestore(userDocument);

    final today = _gameDayService.getCurrentGameDay();

    final todayAnswerDocument =
    await userRef.collection('daily_answers').doc(today).get();

    final pendingChallengesSnapshot = await FirebaseFirestore.instance
        .collection('friend_challenges')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();

    final notifications =
    await _notificationService.getSummary();

    return _HomeData(
      profile: profile,
      hasPlayedToday: todayAnswerDocument.exists,
      pendingChallenges: pendingChallengesSnapshot.docs.length,
      notificationsCount: notifications.total,
    );
  }

  Future<void> _openPage(BuildContext context, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );

    if (!mounted) return;

    setState(() {});
  }

  String _avatarEmoji(String avatar) {
    return AppAvatar.fromId(avatar).emoji;
  }

  double _leagueProgress(int points) {
    if (points >= 500) return 1;
    if (points >= 250) return (points - 250) / 250;
    if (points >= 100) return (points - 100) / 150;
    return points / 100;
  }

  String _nextLeagueText(int points) {
    if (points >= 500) return 'Ya estás en la liga Diamante';
    if (points >= 250) return '${500 - points} puntos para Diamante';
    if (points >= 100) return '${250 - points} puntos para Oro';
    return '${100 - points} puntos para Plata';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FutureBuilder<_HomeData>(
          future: _loadHomeData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'No se pudo cargar tu perfil.',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                  ),
                ),
              );
            }

            final homeData = snapshot.data!;
            final userProfile = homeData.profile;
            final hasPlayedToday = homeData.hasPlayedToday;
            final pendingChallenges = homeData.pendingChallenges;
            final notificationsCount = homeData.notificationsCount;
            final nextLeagueText = _nextLeagueText(userProfile.points);

            final character = pendingChallenges > 0
                ? AppCharacter.mythos
                : AppCharacter.nova;

            final characterMessage = pendingChallenges > 0
                ? 'Jejeje... tienes $pendingChallenges desafío${pendingChallenges > 1 ? 's' : ''} pendiente${pendingChallenges > 1 ? 's' : ''}. ¿Te atreves a responder?'
                : 'Vas muy bien. $nextLeagueText';

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: SizedBox(),
                    ),
                    NotificationBell(
                      count: notificationsCount,
                      onTap: () {
                        _openPage(
                          context,
                          const FriendsPage(),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _HeroProfileCard(
                  username: userProfile.username,
                  avatar: _avatarEmoji(userProfile.avatar),
                  league: userProfile.league,
                  elo: userProfile.elo,
                  points: userProfile.points,
                  progress: _leagueProgress(userProfile.points),
                  nextLeagueText: nextLeagueText,
                ),
                const SizedBox(height: 14),
                CharacterMessageCard(
                  character: character,
                  expression: pendingChallenges > 0
                      ? AppCharacterExpression.laugh
                      : AppCharacterExpression.happy,
                  message: characterMessage,
                  onTap: pendingChallenges > 0
                      ? () {
                    _openPage(
                      context,
                      const FriendsPage(),
                    );
                  }
                      : null,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: '🔥',
                        value: '${userProfile.streak}',
                        label: 'racha',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: '⭐',
                        value: '${userProfile.points}',
                        label: 'puntos',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: '👥',
                        value: '${userProfile.friendsCount}',
                        label: 'amigos',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _DailyChallengeCard(
                  hasPlayedToday: hasPlayedToday,
                  onTap: () {
                    _openPage(
                      context,
                      const DailyGamePage(),
                    );
                  },
                ),
                const SizedBox(height: 16),
                _HomeActionCard(
                  icon: '📊',
                  title: 'Resultados de ayer',
                  subtitle: 'Descubre tus aciertos y suma puntos',
                  highlight: true,
                  onTap: () {
                    _openPage(
                      context,
                      const ResultsPage(),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _HomeActionCard(
                  icon: '🏅',
                  title: 'Ranking global',
                  subtitle: 'Compite contra todos los jugadores',
                  onTap: () {
                    _openPage(
                      context,
                      const RankingPage(),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _HomeActionCard(
                  icon: '👥',
                  title: 'Amigos',
                  subtitle: 'Solicitudes, ranking de amigos y próximos desafíos',
                  onTap: () {
                    _openPage(
                      context,
                      const FriendsPage(),
                    );
                  },
                ),
                const SizedBox(height: 12),
                if (pendingChallenges > 0)
                  _HomeActionCard(
                    icon: '⚔️',
                    title: 'Tienes $pendingChallenges desafío${pendingChallenges > 1 ? 's' : ''}',
                    subtitle: 'Alguien te está esperando para responder',
                    highlight: true,
                    onTap: () {
                      _openPage(
                        context,
                        const FriendsPage(),
                      );
                    },
                  ),
                const SizedBox(height: 12),
                _HomeActionCard(
                  icon: '👤',
                  title: 'Perfil',
                  subtitle: 'Cuenta, privacidad y cerrar sesión',
                  onTap: () {
                    _openPage(
                      context,
                      const ProfilePage(),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HomeData {
  final UserProfileModel profile;
  final bool hasPlayedToday;
  final int pendingChallenges;
  final int notificationsCount;

  const _HomeData({
    required this.profile,
    required this.hasPlayedToday,
    required this.pendingChallenges,
    required this.notificationsCount,
  });
}

class _HeroProfileCard extends StatelessWidget {
  final String username;
  final String avatar;
  final String league;
  final int elo;
  final int points;
  final double progress;
  final String nextLeagueText;

  const _HeroProfileCard({
    required this.username,
    required this.avatar,
    required this.league,
    required this.elo,
    required this.points,
    required this.progress,
    required this.nextLeagueText,
  });

  @override
  Widget build(BuildContext context) {
    final leagueIcon = switch (league) {
      'Plata' => '🥈',
      'Oro' => '🥇',
      'Diamante' => '💎',
      _ => '🥉',
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutBack,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.primary.withAlpha(100),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 250),
                scale: 1.05,
                child: Text(
                  avatar,
                  style: const TextStyle(fontSize: 58),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$leagueIcon $league · ELO $elo',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            nextLeagueText,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 14,
              backgroundColor: const Color(0xFF30363D),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '$points puntos',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress.clamp(0, 1) * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  final bool hasPlayedToday;
  final VoidCallback onTap;

  const _DailyChallengeCard({
    required this.hasPlayedToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: hasPlayedToday ? const Color(0xFF161B22) : AppColors.primary,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasPlayedToday ? '✅ Reto completado' : '🎯 Reto de hoy',
            style: TextStyle(
              color: hasPlayedToday ? AppColors.textPrimary : Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasPlayedToday
                ? 'Mañana descubrirás tus resultados y qué respondió la comunidad.'
                : '3 preguntas rápidas. Las respuestas se revelan mañana.',
            style: TextStyle(
              color: hasPlayedToday ? AppColors.textSecondary : Colors.white,
              fontSize: 15,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          AnimatedGameButton(
            onTap: () async {
              await AppSoundService.playTap();
              onTap();
            },
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  hasPlayedToday ? const Color(0xFF30363D) : Colors.white,
                  foregroundColor:
                  hasPlayedToday ? Colors.white : AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(
                  hasPlayedToday ? 'VER ESTADO' : 'JUGAR AHORA',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 26),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final bool highlight;
  final VoidCallback? onTap;

  const _HomeActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.highlight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(22),
        border: highlight
            ? Border.all(
          color: AppColors.primary.withAlpha(90),
        )
            : null,
      ),
      child: Row(
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );

    if (onTap == null) {
      return card;
    }

    return AnimatedGameButton(
      onTap: () async {
        await AppSoundService.playTap();
        onTap!();
      },
      child: card,
    );
  }
}