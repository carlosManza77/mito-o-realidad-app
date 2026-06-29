import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../friends/friend_service.dart';
import '../ranking_service.dart';

class RankingPlayerCard extends StatelessWidget {
  final int position;
  final RankingUser user;
  final String avatarEmoji;
  final RankingFriendshipStatus friendshipStatus;
  final bool isSendingRequest;
  final String scoreLabel;
  final VoidCallback onAddFriendTap;
  final VoidCallback? onChallengeTap;
  final VoidCallback? onTap;

  const RankingPlayerCard({
    super.key,
    required this.position,
    required this.user,
    required this.avatarEmoji,
    required this.friendshipStatus,
    required this.isSendingRequest,
    required this.scoreLabel,
    required this.onAddFriendTap,
    this.onChallengeTap,
    this.onTap,
  });

  String get _medal {
    if (position == 1) return '🥇';
    if (position == 2) return '🥈';
    if (position == 3) return '🥉';
    return '#$position';
  }

  bool get _canAddFriend => friendshipStatus == RankingFriendshipStatus.none;

  bool get _canChallenge {
    return friendshipStatus == RankingFriendshipStatus.friend &&
        onChallengeTap != null;
  }

  String get _actionText {
    if (_canChallenge) return 'Retar';

    switch (friendshipStatus) {
      case RankingFriendshipStatus.currentUser:
        return 'Tú';
      case RankingFriendshipStatus.friend:
        return 'Amigo';
      case RankingFriendshipStatus.requestSent:
        return 'Enviada';
      case RankingFriendshipStatus.requestReceived:
        return 'Pendiente';
      case RankingFriendshipStatus.none:
        return 'Añadir';
    }
  }

  Color get _actionColor {
    if (_canChallenge) return AppColors.gold;

    switch (friendshipStatus) {
      case RankingFriendshipStatus.currentUser:
      case RankingFriendshipStatus.friend:
        return AppColors.primary;
      case RankingFriendshipStatus.requestSent:
      case RankingFriendshipStatus.requestReceived:
        return Colors.orangeAccent;
      case RankingFriendshipStatus.none:
        return AppColors.gold;
    }
  }

  bool get _actionEnabled {
    if (isSendingRequest) return false;
    if (_canChallenge) return true;
    return _canAddFriend;
  }

  VoidCallback get _actionTap {
    if (_canChallenge) return onChallengeTap!;
    return onAddFriendTap;
  }

  @override
  Widget build(BuildContext context) {
    final showBorder =
        position <= 3 || friendshipStatus == RankingFriendshipStatus.currentUser;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(20),
          border: showBorder
              ? Border.all(
            color: friendshipStatus == RankingFriendshipStatus.currentUser
                ? AppColors.gold.withAlpha(120)
                : AppColors.primary.withAlpha(90),
          )
              : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                _medal,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              avatarEmoji,
              style: const TextStyle(fontSize: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '🔥 ${user.streak} · ${user.league} · ${user.score} $scoreLabel',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _FriendshipActionChip(
              text: _actionText,
              color: _actionColor,
              enabled: _actionEnabled,
              isLoading: isSendingRequest,
              onTap: _actionTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendshipActionChip extends StatelessWidget {
  final String text;
  final Color color;
  final bool enabled;
  final bool isLoading;
  final VoidCallback onTap;

  const _FriendshipActionChip({
    required this.text,
    required this.color,
    required this.enabled,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 82,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? color.withAlpha(35) : const Color(0xFF30363D),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: enabled ? color.withAlpha(120) : const Color(0xFF30363D),
          ),
        ),
        child: isLoading
            ? SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: color,
          ),
        )
            : Text(
          text,
          style: TextStyle(
            color: enabled ? color : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}