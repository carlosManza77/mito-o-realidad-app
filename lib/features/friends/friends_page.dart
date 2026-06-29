import 'package:flutter/material.dart';

import '../../core/avatars/app_avatar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_screen.dart';
import '../achievements/achievement_service.dart';
import '../achievements/widgets/achievement_unlocked_dialog.dart';
import '../challenges/answer_challenge_page.dart';
import '../challenges/models/challenge_model.dart';
import '../challenges/send_challenge_page.dart';
import 'friend_service.dart';
import 'models/friend_request_model.dart';
import '../player_profile/player_public_profile_page.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  static const FriendService _friendService = FriendService();
  static const AchievementService _achievementService = AchievementService();

  final TextEditingController _usernameController = TextEditingController();

  late Future<FriendsData> _friendsFuture;

  bool _isLoadingAction = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _friendsFuture = _friendService.loadFriendsData();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _friendsFuture = _friendService.loadFriendsData();
    });
  }

  String _avatarEmoji(String avatar) {
    return AppAvatar.fromId(avatar).emoji;
  }

  Future<void> _sendFriendRequest() async {
    if (_isLoadingAction) {
      return;
    }

    setState(() {
      _isLoadingAction = true;
      _message = null;
    });

    try {
      final message = await _friendService.sendFriendRequest(
        username: _usernameController.text,
      );

      if (!mounted) {
        return;
      }

      _usernameController.clear();

      setState(() {
        _message = message;
      });

      _refresh();
    } on FriendActionException catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message = e.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message = 'No se pudo enviar la solicitud. Inténtalo de nuevo.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAction = false;
        });
      }
    }
  }

  Future<void> _acceptRequest(FriendRequestModel request) async {
    if (_isLoadingAction) {
      return;
    }

    setState(() {
      _isLoadingAction = true;
      _message = null;
    });

    try {
      final message = await _friendService.acceptRequest(
        request: request,
      );

      final unlockedAchievements =
      await _achievementService.checkAndUnlockAchievements(
        userId: request.toUserId,
      );

      if (!mounted) {
        return;
      }

      if (unlockedAchievements.isNotEmpty) {
        await showDialog(
          context: context,
          builder: (_) => AchievementUnlockedDialog(
            achievements: unlockedAchievements,
          ),
        );
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _message = message;
      });

      _refresh();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message = 'No se pudo aceptar la solicitud.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAction = false;
        });
      }
    }
  }

  Future<void> _rejectRequest(FriendRequestModel request) async {
    if (_isLoadingAction) {
      return;
    }

    setState(() {
      _isLoadingAction = true;
      _message = null;
    });

    try {
      final message = await _friendService.rejectRequest(
        request: request,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _message = message;
      });

      _refresh();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message = 'No se pudo rechazar la solicitud.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAction = false;
        });
      }
    }
  }

  Future<void> _openChallenge(ChallengeModel challenge) async {
    final answered = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AnswerChallengePage(
          challenge: challenge,
        ),
      ),
    );

    if (answered == true && mounted) {
      _refresh();
    }
  }

  void _openSendChallenge({
    required FriendViewModel friend,
    required FriendsData data,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SendChallengePage(
          friendId: friend.id,
          friendUsername: friend.username,
          friendAvatar: friend.avatar,
          currentUsername: data.currentUsername,
          currentAvatar: data.currentAvatar,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Amigos',
      child: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: FutureBuilder<FriendsData>(
          future: _friendsFuture,
          builder: (context, snapshot) {
            final data = snapshot.data;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const _FriendsHeader(),
                const SizedBox(height: 24),
                _AddFriendCard(
                  controller: _usernameController,
                  isLoading: _isLoadingAction,
                  onAdd: _sendFriendRequest,
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _message!,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _SectionTitle(title: 'Solicitudes recibidas'),
                const SizedBox(height: 12),
                _RequestsSection(
                  isLoading: snapshot.connectionState == ConnectionState.waiting,
                  hasError: snapshot.hasError,
                  requests: data?.requests ?? const [],
                  avatarEmoji: _avatarEmoji,
                  onAccept: _acceptRequest,
                  onReject: _rejectRequest,
                ),
                const SizedBox(height: 24),
                _SectionTitle(title: 'Desafíos pendientes'),
                const SizedBox(height: 12),
                _ChallengesSection(
                  isLoading: snapshot.connectionState == ConnectionState.waiting,
                  hasError: snapshot.hasError,
                  challenges: data?.pendingChallenges ?? const [],
                  avatarEmoji: _avatarEmoji,
                  onTap: _openChallenge,
                ),
                const SizedBox(height: 24),
                _SectionTitle(title: 'Ranking de amigos'),
                const SizedBox(height: 12),
                _FriendsRankingSection(
                  isLoading: snapshot.connectionState == ConnectionState.waiting,
                  hasError: snapshot.hasError,
                  data: data,
                  avatarEmoji: _avatarEmoji,
                  onChallengeTap: _openSendChallenge,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FriendsHeader extends StatelessWidget {
  const _FriendsHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amigos',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Envía solicitudes, acepta amigos y compite con ellos.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _RequestsSection extends StatelessWidget {
  final bool isLoading;
  final bool hasError;
  final List<FriendRequestModel> requests;
  final String Function(String avatar) avatarEmoji;
  final ValueChanged<FriendRequestModel> onAccept;
  final ValueChanged<FriendRequestModel> onReject;

  const _RequestsSection({
    required this.isLoading,
    required this.hasError,
    required this.requests,
    required this.avatarEmoji,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _LoadingCard();
    }

    if (hasError) {
      return const _FriendsMessage(
        icon: '⚠️',
        message: 'No se pudieron cargar tus amigos.',
      );
    }

    if (requests.isEmpty) {
      return const _FriendsMessage(
        icon: '📭',
        message: 'No tienes solicitudes pendientes.',
      );
    }

    return Column(
      children: requests
          .map(
            (request) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _FriendRequestCard(
            request: request,
            avatarEmoji: avatarEmoji(request.fromAvatar),
            onAccept: () => onAccept(request),
            onReject: () => onReject(request),
          ),
        ),
      )
          .toList(),
    );
  }
}

class _ChallengesSection extends StatelessWidget {
  final bool isLoading;
  final bool hasError;
  final List<ChallengeModel> challenges;
  final String Function(String avatar) avatarEmoji;
  final ValueChanged<ChallengeModel> onTap;

  const _ChallengesSection({
    required this.isLoading,
    required this.hasError,
    required this.challenges,
    required this.avatarEmoji,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _LoadingCard();
    }

    if (hasError) {
      return const _FriendsMessage(
        icon: '⚠️',
        message: 'No se pudieron cargar tus desafíos.',
      );
    }

    if (challenges.isEmpty) {
      return const _FriendsMessage(
        icon: '⚔️',
        message: 'No tienes desafíos pendientes.',
      );
    }

    return Column(
      children: challenges
          .map(
            (challenge) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ChallengeCard(
            challenge: challenge,
            avatarEmoji: avatarEmoji(challenge.fromAvatar),
            onTap: () => onTap(challenge),
          ),
        ),
      )
          .toList(),
    );
  }
}

class _FriendsRankingSection extends StatelessWidget {
  final bool isLoading;
  final bool hasError;
  final FriendsData? data;
  final String Function(String avatar) avatarEmoji;
  final void Function({
  required FriendViewModel friend,
  required FriendsData data,
  }) onChallengeTap;

  const _FriendsRankingSection({
    required this.isLoading,
    required this.hasError,
    required this.data,
    required this.avatarEmoji,
    required this.onChallengeTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _LoadingCard();
    }

    if (hasError) {
      return const _FriendsMessage(
        icon: '⚠️',
        message: 'No se pudo cargar el ranking de amigos.',
      );
    }

    final friendsData = data;

    if (friendsData == null || friendsData.friends.isEmpty) {
      return const _FriendsMessage(
        icon: '👥',
        message: 'Todavía no tienes amigos. Envía una solicitud para empezar.',
      );
    }

    return Column(
      children: friendsData.friends.asMap().entries.map(
            (entry) {
          final friend = entry.value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _FriendCard(
              position: entry.key + 1,
              friend: friend,
              avatarEmoji: avatarEmoji(friend.avatar),
              onProfileTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlayerPublicProfilePage(
                    userId: friend.id,
                  ),
                ),
              ),
              onChallengeTap: () => onChallengeTap(
                friend: friend,
                data: friendsData,
              ),
            ),
          );
        },
      ).toList(),
    );
  }
}

class _AddFriendCard extends StatelessWidget {
  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onAdd;

  const _AddFriendCard({
    required this.controller,
    required this.isLoading,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onAdd(),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
            ),
            decoration: InputDecoration(
              hintText: 'Nombre de usuario',
              hintStyle: const TextStyle(
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: const Color(0xFF0D1117),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: isLoading ? null : onAdd,
              child: isLoading
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Enviar solicitud',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendRequestCard extends StatelessWidget {
  final FriendRequestModel request;
  final String avatarEmoji;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _FriendRequestCard({
    required this.request,
    required this.avatarEmoji,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withAlpha(80),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                avatarEmoji,
                style: const TextStyle(fontSize: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '${request.fromUsername} quiere ser tu amigo',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  child: const Text('Rechazar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onAccept,
                  child: const Text(
                    'Aceptar',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FriendCard extends StatelessWidget {
  final int position;
  final FriendViewModel friend;
  final String avatarEmoji;
  final VoidCallback onProfileTap;
  final VoidCallback onChallengeTap;

  const _FriendCard({
    required this.position,
    required this.friend,
    required this.avatarEmoji,
    required this.onProfileTap,
    required this.onChallengeTap,
  });

  String get _positionText {
    if (position == 1) return '🥇';
    if (position == 2) return '🥈';
    if (position == 3) return '🥉';

    return '#$position';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onProfileTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    _positionText,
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
                        friend.username,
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
                        '${friend.league} · 🔥 ${friend.streak}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${friend.points} pts',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.sports_martial_arts),
                label: const Text(
                  'Retar',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: onChallengeTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final ChallengeModel challenge;
  final String avatarEmoji;
  final VoidCallback onTap;

  const _ChallengeCard({
    required this.challenge,
    required this.avatarEmoji,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.gold.withAlpha(90),
          ),
        ),
        child: Row(
          children: [
            Text(
              avatarEmoji,
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${challenge.fromUsername} te ha retado',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${challenge.category} · +${challenge.points} puntos',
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
      ),
    );
  }
}

class _FriendsMessage extends StatelessWidget {
  final String icon;
  final String message;

  const _FriendsMessage({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 48),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 20),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      ),
    );
  }
}