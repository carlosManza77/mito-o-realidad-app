import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/avatars/app_avatar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_screen.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/app_stat_card.dart';
import '../../core/widgets/app_tile.dart';
import '../achievements/achievement_definitions.dart';
import '../challenges/send_challenge_page.dart';
import '../friends/friend_service.dart';

class PlayerPublicProfilePage extends StatefulWidget {
  final String userId;

  const PlayerPublicProfilePage({
    super.key,
    required this.userId,
  });

  @override
  State<PlayerPublicProfilePage> createState() =>
      _PlayerPublicProfilePageState();
}

class _PlayerPublicProfilePageState extends State<PlayerPublicProfilePage> {
  static const FriendService _friendService = FriendService();

  late Future<_PublicProfileData> _profileFuture;

  bool _isSendingRequest = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<_PublicProfileData> _loadProfile() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .get();

    final userData = userDoc.data();

    if (userData == null) {
      throw Exception('Usuario no encontrado.');
    }

    final achievementsSnapshot =
    await userDoc.reference.collection('achievements').get();

    final friendshipStatus = await _friendService.loadFriendshipStatusData();

    return _PublicProfileData(
      id: widget.userId,
      username: _readString(userData['username'], fallback: 'Usuario'),
      avatar: _readString(userData['avatar'], fallback: 'owl'),
      league: _readString(userData['league'], fallback: 'Bronce'),
      points: _readInt(userData['points']),
      streak: _readInt(userData['streak']),
      friendsCount: _readInt(userData['friendsCount']),
      challengesWon: _readInt(userData['challengesWon']),
      achievementsCount: achievementsSnapshot.docs.length,
      totalAchievements: AchievementDefinitions.achievements.length,
      friendshipStatus: friendshipStatus,
      socialStatus: friendshipStatus.statusFor(widget.userId),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _profileFuture = _loadProfile();
    });

    await _profileFuture;
  }

  Future<void> _sendFriendRequest(_PublicProfileData profile) async {
    if (_isSendingRequest) return;

    setState(() {
      _isSendingRequest = true;
    });

    try {
      final message = await _friendService.sendFriendRequestToUser(
        toUserId: profile.id,
        fallbackUsername: profile.username,
      );

      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'Solicitud enviada',
        message: message,
        type: AppSnackBarType.success,
      );

      await _refresh();
    } catch (e) {
      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'No se pudo enviar',
        message: e.toString(),
        type: AppSnackBarType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingRequest = false;
        });
      }
    }
  }

  Future<void> _openChallengePage(_PublicProfileData profile) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SendChallengePage(
          friendId: profile.id,
          friendUsername: profile.username,
          friendAvatar: profile.avatar,
          currentUsername: profile.friendshipStatus.currentUsername,
          currentAvatar: profile.friendshipStatus.currentAvatar,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _refresh();
    }
  }

  static String _readString(
      dynamic value, {
        required String fallback,
      }) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }

    return fallback;
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Jugador',
      child: FutureBuilder<_PublicProfileData>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoading(
              message: 'Cargando perfil...',
            );
          }

          if (snapshot.hasError) {
            return const AppEmptyState(
              icon: '⚠️',
              title: 'No se pudo cargar',
              message: 'Este perfil no está disponible ahora mismo.',
            );
          }

          final profile = snapshot.data!;

          return RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: const Color(0xFF161B22),
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _ProfileHero(profile: profile),
                const SizedBox(height: 18),
                _ProfileActions(
                  profile: profile,
                  isSendingRequest: _isSendingRequest,
                  onAddFriendTap: () => _sendFriendRequest(profile),
                  onChallengeTap: () => _openChallengePage(profile),
                ),
                const SizedBox(height: 18),
                _StatsGrid(profile: profile),
                const SizedBox(height: 22),
                AppCard(
                  type: AppCardType.highlighted,
                  child: Column(
                    children: [
                      AppTile(
                        icon: '🏆',
                        title: 'Logros',
                        subtitle:
                        '${profile.achievementsCount}/${profile.totalAchievements} desbloqueados',
                      ),
                      const SizedBox(height: 12),
                      AppTile(
                        icon: '⚔️',
                        title: 'Desafíos ganados',
                        subtitle: '${profile.challengesWon} victorias',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  final _PublicProfileData profile;

  const _ProfileHero({
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: AppCardType.reward,
      showShadow: true,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            AppAvatar.fromId(profile.avatar).emoji,
            style: const TextStyle(fontSize: 82),
          ),
          const SizedBox(height: 12),
          Text(
            profile.username,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 34,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${profile.league} · ${profile.points} puntos',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            profile.socialStatusText,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActions extends StatelessWidget {
  final _PublicProfileData profile;
  final bool isSendingRequest;
  final VoidCallback onAddFriendTap;
  final VoidCallback onChallengeTap;

  const _ProfileActions({
    required this.profile,
    required this.isSendingRequest,
    required this.onAddFriendTap,
    required this.onChallengeTap,
  });

  @override
  Widget build(BuildContext context) {
    switch (profile.socialStatus) {
      case RankingFriendshipStatus.currentUser:
        return const AppCard(
          type: AppCardType.highlighted,
          child: Text(
            'Este es tu perfil público.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        );

      case RankingFriendshipStatus.friend:
        return AppButton(
          text: 'RETAR',
          icon: Icons.sports_martial_arts_rounded,
          type: AppButtonType.reward,
          onTap: onChallengeTap,
        );

      case RankingFriendshipStatus.none:
        return AppButton(
          text: 'AÑADIR AMIGO',
          icon: Icons.person_add_alt_1_rounded,
          type: AppButtonType.primary,
          isLoading: isSendingRequest,
          onTap: isSendingRequest ? null : onAddFriendTap,
        );

      case RankingFriendshipStatus.requestSent:
        return const AppCard(
          type: AppCardType.warning,
          child: Text(
            'Solicitud enviada. Esperando respuesta.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        );

      case RankingFriendshipStatus.requestReceived:
        return const AppCard(
          type: AppCardType.warning,
          child: Text(
            'Este jugador ya te ha enviado una solicitud. Puedes aceptarla en Amigos.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              height: 1.35,
            ),
          ),
        );
    }
  }
}

class _StatsGrid extends StatelessWidget {
  final _PublicProfileData profile;

  const _StatsGrid({
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AppStatCard(
                icon: '🔥',
                value: '${profile.streak}',
                label: 'racha',
                type: AppStatCardType.warning,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppStatCard(
                icon: '⭐',
                value: '${profile.points}',
                label: 'puntos',
                type: AppStatCardType.reward,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppStatCard(
                icon: '👥',
                value: '${profile.friendsCount}',
                label: 'amigos',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppStatCard(
                icon: '🏆',
                value: '${profile.achievementsCount}',
                label: 'logros',
                type: AppStatCardType.highlighted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PublicProfileData {
  final String id;
  final String username;
  final String avatar;
  final String league;
  final int points;
  final int streak;
  final int friendsCount;
  final int challengesWon;
  final int achievementsCount;
  final int totalAchievements;
  final FriendshipStatusData friendshipStatus;
  final RankingFriendshipStatus socialStatus;

  const _PublicProfileData({
    required this.id,
    required this.username,
    required this.avatar,
    required this.league,
    required this.points,
    required this.streak,
    required this.friendsCount,
    required this.challengesWon,
    required this.achievementsCount,
    required this.totalAchievements,
    required this.friendshipStatus,
    required this.socialStatus,
  });

  String get socialStatusText {
    switch (socialStatus) {
      case RankingFriendshipStatus.currentUser:
        return 'Tu perfil';
      case RankingFriendshipStatus.friend:
        return 'Amigo';
      case RankingFriendshipStatus.requestSent:
        return 'Solicitud enviada';
      case RankingFriendshipStatus.requestReceived:
        return 'Solicitud pendiente';
      case RankingFriendshipStatus.none:
        return 'Jugador global';
    }
  }
}