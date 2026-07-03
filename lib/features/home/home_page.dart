import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/avatars/app_avatar.dart';
import '../../core/game_day/game_day_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_hero_profile_card.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_section_title.dart';
import '../../core/widgets/app_stat_card.dart';
import '../../core/widgets/app_tile.dart';
import '../../core/widgets/character_message_card.dart';
import '../daily_game/daily_game_page.dart';
import '../friends/friends_page.dart';
import '../notifications/app_notification_service.dart';
import '../notifications/notification_engine.dart';
import '../notifications/notifications_page.dart';
import '../notifications/push_notification_service.dart';
import '../notifications/widgets/notification_bell.dart';
import '../profile/models/user_profile_model.dart';
import '../profile/profile_page.dart';
import '../ranking/ranking_page.dart';
import '../results/results_page.dart';
import '../achievements/achievements_page.dart';
import '../competition/competition_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GameDayService _gameDayService = const GameDayService();

  final AppNotificationService _notificationService =
  const AppNotificationService();

  final NotificationEngine _notificationEngine = const NotificationEngine();

  final PushNotificationService _pushNotificationService =
  const PushNotificationService();

  bool _pushInitialized = false;

  late Future<_HomeData> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = _loadHomeData();
  }

  Future<_HomeData> _loadHomeData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final userDocument = await userRef.get();

    if (!userDocument.exists) {
      throw Exception('No existe perfil de usuario.');
    }

    if (!_pushInitialized) {
      _pushInitialized = true;
      await _pushNotificationService.initializeForCurrentUser();
    }

    await _notificationEngine.sync(userId: user.uid);

    final profile = UserProfileModel.fromFirestore(userDocument);
    final today = _gameDayService.getCurrentGameDay();

    final todayAnswerDocument =
    await userRef.collection('daily_answers').doc(today).get();

    final pendingChallengesSnapshot = await FirebaseFirestore.instance
        .collection('friend_challenges')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();

    final notifications = await _notificationService.getSummary();

    return _HomeData(
      profile: profile,
      hasPlayedToday: todayAnswerDocument.exists,
      pendingChallenges: pendingChallengesSnapshot.docs.length,
      notificationsCount: notifications.total,
    );
  }

  Future<void> _refreshHome() async {
    setState(() {
      _homeFuture = _loadHomeData();
    });

    await _homeFuture;
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );

    if (!mounted) {
      return;
    }

    await _refreshHome();
  }

  Future<void> _openNotifications() async {
    final route = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationsPage(),
      ),
    );

    if (!mounted) {
      return;
    }

    await _refreshHome();

    if (route == 'friends') {
      await _openPage(const FriendsPage());
    } else if (route == 'results') {
      await _openPage(const ResultsPage());
    } else if (route == 'ranking') {
      await _openPage(const RankingPage());
    } else if (route == 'profile') {
      await _openPage(const ProfilePage());
    }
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
          future: _homeFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AppLoading(
                message: 'Nova está preparando tu inicio...',
              );
            }

            if (snapshot.hasError) {
              return AppEmptyState(
                icon: '⚠️',
                title: 'No se pudo cargar tu perfil',
                message:
                'Revisa tu conexión e inténtalo de nuevo en unos segundos.',
                buttonText: 'REINTENTAR',
                onButtonTap: _refreshHome,
              );
            }

            final homeData = snapshot.data!;
            final profile = homeData.profile;
            final nextLeagueText = _nextLeagueText(profile.points);

            return RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: const Color(0xFF161B22),
              onRefresh: _refreshHome,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _HomeHeader(
                    username: profile.username,
                    notificationsCount: homeData.notificationsCount,
                    onNotificationsTap: _openNotifications,
                  ),
                  const SizedBox(height: 16),
                  _DailyMissionCard(
                    hasPlayedToday: homeData.hasPlayedToday,
                    onTap: () => _openPage(const DailyGamePage()),
                  ),
                  const SizedBox(height: 16),
                  AppHeroProfileCard(
                    username: profile.username,
                    avatar: _avatarEmoji(profile.avatar),
                    league: profile.league,
                    elo: profile.elo,
                    points: profile.points,
                    progress: _leagueProgress(profile.points),
                    nextLeagueText: nextLeagueText,
                    onTap: () => _openPage(const ProfilePage()),
                  ),
                  const SizedBox(height: 16),
                  _HomeStatsRow(
                    streak: profile.streak,
                    points: profile.points,
                    friendsCount: profile.friendsCount,
                  ),
                  const SizedBox(height: 20),
                  _TodayGoalsCard(
                    hasPlayedToday: homeData.hasPlayedToday,
                    pendingChallenges: homeData.pendingChallenges,
                    streak: profile.streak,
                    nextLeagueText: nextLeagueText,
                    onPlayTap: () => _openPage(const DailyGamePage()),
                    onFriendsTap: () => _openPage(const FriendsPage()),
                    onRankingTap: () => _openPage(const RankingPage()),
                  ),
                  const SizedBox(height: 20),
                  _HomeCharacterMessage(
                    pendingChallenges: homeData.pendingChallenges,
                    nextLeagueText: nextLeagueText,
                    onTap: homeData.pendingChallenges > 0
                        ? () => _openPage(const FriendsPage())
                        : null,
                  ),
                  const SizedBox(height: 22),
                  const AppSectionTitle(
                    title: 'Actividad',
                    subtitle: 'Todo lo importante para volver cada día.',
                  ),
                  _ActivityTile(
                    icon: '📊',
                    title: 'Resultados de ayer',
                    subtitle: 'Descubre tus aciertos y suma puntos',
                    type: AppTileType.highlighted,
                    onTap: () => _openPage(const ResultsPage()),
                  ),
                  if (homeData.pendingChallenges > 0) ...[
                    const SizedBox(height: 12),
                    _ActivityTile(
                      icon: '⚔️',
                      title:
                      '${homeData.pendingChallenges} desafío${homeData.pendingChallenges > 1 ? 's' : ''} pendiente${homeData.pendingChallenges > 1 ? 's' : ''}',
                      subtitle: 'Responde antes de que caduquen',
                      type: AppTileType.warning,
                      onTap: () => _openPage(const FriendsPage()),
                    ),
                  ],
                  const SizedBox(height: 22),
                  const AppSectionTitle(
                    title: 'Explora',
                    subtitle: 'Compite, reta y mejora tu perfil.',
                  ),
                  AppTile(
                    icon: '🏆',
                    title: 'Logros',
                    subtitle: 'Desbloquea recompensas y presume de progreso',
                    type: AppTileType.reward,
                    onTap: () => _openPage(const AchievementsPage()),
                  ),
                  const SizedBox(height: 12),
                  AppTile(
                    icon: '🏆',
                    title: 'Competición',
                    subtitle: 'Temporada, ranking semanal y progreso V3',
                    type: AppTileType.reward,
                    onTap: () => _openPage(const CompetitionPage()),
                  ),
                  const SizedBox(height: 12),
                  AppTile(
                    icon: '🏅',
                    title: 'Ranking global',
                    subtitle: 'Mira tu posición y añade jugadores',
                    onTap: () => _openPage(const RankingPage()),
                  ),
                  const SizedBox(height: 12),
                  AppTile(
                    icon: '👥',
                    title: 'Amigos',
                    subtitle: 'Solicitudes, ranking de amigos y desafíos',
                    onTap: () => _openPage(const FriendsPage()),
                  ),
                  const SizedBox(height: 12),
                  AppTile(
                    icon: '👤',
                    title: 'Perfil',
                    subtitle: 'Cuenta, privacidad y progreso',
                    onTap: () => _openPage(const ProfilePage()),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final String username;
  final int notificationsCount;
  final VoidCallback onNotificationsTap;

  const _HomeHeader({
    required this.username,
    required this.notificationsCount,
    required this.onNotificationsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Hola, $username 👋',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        NotificationBell(
          count: notificationsCount,
          onTap: onNotificationsTap,
        ),
      ],
    );
  }
}

class _DailyMissionCard extends StatelessWidget {
  final bool hasPlayedToday;
  final VoidCallback onTap;

  const _DailyMissionCard({
    required this.hasPlayedToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
    hasPlayedToday ? const Color(0xFF161B22) : AppColors.primary;

    final textColor = hasPlayedToday ? AppColors.textPrimary : Colors.white;

    final subtitleColor = hasPlayedToday ? AppColors.textSecondary : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(30),
          boxShadow: hasPlayedToday
              ? null
              : [
            BoxShadow(
              color: AppColors.primary.withAlpha(60),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(
              hasPlayedToday ? '✅' : '🎯',
              style: const TextStyle(fontSize: 48),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasPlayedToday ? 'Reto completado' : 'Reto diario listo',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasPlayedToday
                        ? 'Mañana descubrirás tus resultados.'
                        : '3 preguntas rápidas. Juega ahora.',
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 15,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: subtitleColor,
              size: 32,
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayGoalsCard extends StatelessWidget {
  final bool hasPlayedToday;
  final int pendingChallenges;
  final int streak;
  final String nextLeagueText;
  final VoidCallback onPlayTap;
  final VoidCallback onFriendsTap;
  final VoidCallback onRankingTap;

  const _TodayGoalsCard({
    required this.hasPlayedToday,
    required this.pendingChallenges,
    required this.streak,
    required this.nextLeagueText,
    required this.onPlayTap,
    required this.onFriendsTap,
    required this.onRankingTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.primary.withAlpha(70),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Objetivos de hoy',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          _GoalRow(
            completed: hasPlayedToday,
            title: hasPlayedToday ? 'Reto diario completado' : 'Juega el reto diario',
            subtitle: hasPlayedToday
                ? 'Has protegido tu progreso de hoy'
                : 'Mantén viva tu racha',
            onTap: onPlayTap,
          ),
          const SizedBox(height: 12),
          _GoalRow(
            completed: pendingChallenges == 0,
            title: pendingChallenges > 0
                ? 'Responde $pendingChallenges desafío${pendingChallenges > 1 ? 's' : ''}'
                : 'Sin desafíos pendientes',
            subtitle: pendingChallenges > 0
                ? 'Puedes ganar puntos extra'
                : 'Todo al día por ahora',
            onTap: onFriendsTap,
          ),
          const SizedBox(height: 12),
          _GoalRow(
            completed: false,
            title: nextLeagueText,
            subtitle: streak >= 3
                ? 'Tu racha de $streak días te está impulsando'
                : 'Sube posiciones en el ranking',
            onTap: onRankingTap,
          ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  final bool completed;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GoalRow({
    required this.completed,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = completed ? AppColors.primary : AppColors.gold;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accentColor.withAlpha(70),
          ),
        ),
        child: Row(
          children: [
            Text(
              completed ? '✅' : '⬜',
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeCharacterMessage extends StatelessWidget {
  final int pendingChallenges;
  final String nextLeagueText;
  final VoidCallback? onTap;

  const _HomeCharacterMessage({
    required this.pendingChallenges,
    required this.nextLeagueText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasChallenges = pendingChallenges > 0;

    return CharacterMessageCard(
      character: hasChallenges ? AppCharacter.mythos : AppCharacter.nova,
      expression: hasChallenges
          ? AppCharacterExpression.laugh
          : AppCharacterExpression.happy,
      message: hasChallenges
          ? 'Jejeje... tienes $pendingChallenges desafío${pendingChallenges > 1 ? 's' : ''} pendiente${pendingChallenges > 1 ? 's' : ''}. ¿Te atreves?'
          : 'Buen ritmo. $nextLeagueText',
      onTap: onTap,
    );
  }
}

class _HomeStatsRow extends StatelessWidget {
  final int streak;
  final int points;
  final int friendsCount;

  const _HomeStatsRow({
    required this.streak,
    required this.points,
    required this.friendsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppStatCard(
            icon: '🔥',
            value: '$streak',
            label: 'racha',
            type: streak >= 3 ? AppStatCardType.warning : AppStatCardType.normal,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppStatCard(
            icon: '⭐',
            value: '$points',
            label: 'puntos',
            type: AppStatCardType.reward,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppStatCard(
            icon: '👥',
            value: '$friendsCount',
            label: 'amigos',
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final AppTileType type;
  final VoidCallback onTap;

  const _ActivityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      type: type,
      onTap: onTap,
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