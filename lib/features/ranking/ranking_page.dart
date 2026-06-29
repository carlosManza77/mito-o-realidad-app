import 'package:flutter/material.dart';

import '../../core/avatars/app_avatar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_screen.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../challenges/send_challenge_page.dart';
import '../friends/friend_service.dart';
import '../player_profile/player_public_profile_page.dart';
import 'ranking_service.dart';
import 'widgets/my_position_card.dart';
import 'widgets/ranking_player_card.dart';

class RankingPage extends StatefulWidget {
  const RankingPage({super.key});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  static const RankingService _rankingService = RankingService();
  static const FriendService _friendService = FriendService();

  RankingType _rankingType = RankingType.global;

  late Future<_RankingData> _rankingFuture;

  final Set<String> _sendingRequests = {};

  @override
  void initState() {
    super.initState();
    _rankingFuture = _loadRankingData();
  }

  Future<_RankingData> _loadRankingData() async {
    final ranking = _rankingType == RankingType.weekly
        ? await _rankingService.loadWeeklyRanking()
        : await _rankingService.loadGlobalRanking();

    final friendshipStatus = await _friendService.loadFriendshipStatusData();

    return _RankingData(
      ranking: ranking,
      friendshipStatus: friendshipStatus,
    );
  }

  Future<void> _refreshRanking() async {
    setState(() {
      _rankingFuture = _loadRankingData();
    });

    await _rankingFuture;
  }

  void _changeRankingType(RankingType type) {
    if (_rankingType == type) return;

    setState(() {
      _rankingType = type;
      _rankingFuture = _loadRankingData();
    });
  }

  Future<void> _sendFriendRequest(RankingUser user) async {
    if (_sendingRequests.contains(user.id)) return;

    setState(() {
      _sendingRequests.add(user.id);
    });

    try {
      final message = await _friendService.sendFriendRequestToUser(
        toUserId: user.id,
        fallbackUsername: user.username,
      );

      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'Solicitud enviada',
        message: message,
        type: AppSnackBarType.success,
      );

      await _refreshRanking();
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
          _sendingRequests.remove(user.id);
        });
      }
    }
  }

  Future<void> _openChallengePage({
    required RankingUser user,
    required FriendshipStatusData friendshipStatus,
  }) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SendChallengePage(
          friendId: user.id,
          friendUsername: user.username,
          friendAvatar: user.avatar,
          currentUsername: friendshipStatus.currentUsername,
          currentAvatar: friendshipStatus.currentAvatar,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _refreshRanking();
    }
  }

  Future<void> _openPlayerProfile(RankingUser user) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerPublicProfilePage(
          userId: user.id,
        ),
      ),
    );

    if (!mounted) return;

    await _refreshRanking();
  }

  String _avatarEmoji(String avatar) {
    return AppAvatar.fromId(avatar).emoji;
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Ranking',
      child: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: const Color(0xFF161B22),
        onRefresh: _refreshRanking,
        child: FutureBuilder<_RankingData>(
          future: _rankingFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (snapshot.hasError) {
              return const _RankingMessage(
                icon: '⚠️',
                title: 'No se pudo cargar el ranking',
                message: 'Inténtalo de nuevo más tarde.',
              );
            }

            final data = snapshot.data!;
            final ranking = data.ranking;
            final users = data.users;

            if (users.isEmpty) {
              return const _RankingMessage(
                icon: '🏅',
                title: 'Ranking vacío',
                message: 'Cuando haya jugadores con puntos aparecerán aquí.',
              );
            }

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  ranking.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ranking.subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                _RankingTypeSelector(
                  selectedType: _rankingType,
                  onChanged: _changeRankingType,
                ),
                const SizedBox(height: 24),
                ...users.asMap().entries.map(
                      (entry) {
                    final user = entry.value;
                    final friendshipStatus =
                    data.friendshipStatus.statusFor(user.id);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RankingPlayerCard(
                        position: entry.key + 1,
                        user: user,
                        avatarEmoji: _avatarEmoji(user.avatar),
                        friendshipStatus: friendshipStatus,
                        scoreLabel: ranking.scoreLabel,
                        isSendingRequest: _sendingRequests.contains(user.id),
                        onAddFriendTap: () => _sendFriendRequest(user),
                        onChallengeTap: () => _openChallengePage(
                          user: user,
                          friendshipStatus: data.friendshipStatus,
                        ),
                        onTap: () => _openPlayerProfile(user),
                      ),
                    );
                  },
                ),
                MyPositionCard(
                  ranking: ranking,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RankingData {
  final RankingData ranking;
  final FriendshipStatusData friendshipStatus;

  const _RankingData({
    required this.ranking,
    required this.friendshipStatus,
  });

  List<RankingUser> get users => ranking.topUsers;
}

class _RankingTypeSelector extends StatelessWidget {
  final RankingType selectedType;
  final ValueChanged<RankingType> onChanged;

  const _RankingTypeSelector({
    required this.selectedType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SelectorButton(
            text: 'Global',
            selected: selectedType == RankingType.global,
            onTap: () => onChanged(RankingType.global),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SelectorButton(
            text: 'Semanal',
            selected: selectedType == RankingType.weekly,
            onTap: () => onChanged(RankingType.weekly),
          ),
        ),
      ],
    );
  }
}

class _SelectorButton extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _SelectorButton({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFF30363D),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _RankingMessage extends StatelessWidget {
  final String icon;
  final String title;
  final String message;

  const _RankingMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          Text(
            icon,
            style: const TextStyle(fontSize: 76),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}