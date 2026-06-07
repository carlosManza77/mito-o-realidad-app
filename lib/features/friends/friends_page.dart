import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'models/friend_request_model.dart';
import '../../core/widgets/app_screen.dart';

import '../challenges/send_challenge_page.dart';
import '../challenges/answer_challenge_page.dart';
import '../challenges/challenge_service.dart';
import '../challenges/models/challenge_model.dart';

import '../achievements/achievement_service.dart';
import '../achievements/widgets/achievement_unlocked_dialog.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final TextEditingController _usernameController = TextEditingController();
  final ChallengeService _challengeService = const ChallengeService();
  final AchievementService _achievementService = const AchievementService();

  bool _isLoadingAction = false;
  String? _message;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  String _normalizeUsername(String username) {
    return username.trim().toLowerCase();
  }

  String _avatarEmoji(String avatar) {
    switch (avatar) {
      case 'fox':
        return '🦊';
      case 'lion':
        return '🦁';
      case 'panda':
        return '🐼';
      case 'wolf':
        return '🐺';
      case 'owl':
      default:
        return '🦉';
    }
  }

  String _requestId({
    required String fromUserId,
    required String toUserId,
  }) {
    return '${fromUserId}_$toUserId';
  }

  Future<void> _sendFriendRequest() async {
    final username = _usernameController.text.trim();

    if (username.length < 3 || _isLoadingAction) {
      return;
    }

    setState(() {
      _isLoadingAction = true;
      _message = null;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        throw Exception('No hay usuario autenticado.');
      }

      final firestore = FirebaseFirestore.instance;
      final normalizedUsername = _normalizeUsername(username);

      final usernameDoc = await firestore
          .collection('usernames')
          .doc(normalizedUsername)
          .get();

      if (!usernameDoc.exists) {
        setState(() {
          _message = 'No existe ningún usuario con ese nombre.';
        });
        return;
      }

      final toUserId = usernameDoc.data()?['uid'];

      if (toUserId == null || toUserId is! String) {
        throw Exception('Usuario inválido.');
      }

      if (toUserId == currentUser.uid) {
        setState(() {
          _message = 'No puedes enviarte una solicitud a ti mismo.';
        });
        return;
      }

      final currentUserRef =
      firestore.collection('users').doc(currentUser.uid);
      final toUserRef = firestore.collection('users').doc(toUserId);

      final currentUserFriendRef =
      currentUserRef.collection('friends').doc(toUserId);

      final existingFriend = await currentUserFriendRef.get();

      if (existingFriend.exists) {
        setState(() {
          _message = 'Ese usuario ya está en tu lista de amigos.';
        });
        return;
      }

      final currentUserDoc = await currentUserRef.get();
      final toUserDoc = await toUserRef.get();

      final currentUserData = currentUserDoc.data();
      final toUserData = toUserDoc.data();

      if (currentUserData == null || toUserData == null) {
        throw Exception('No se pudo cargar el perfil.');
      }

      final directRequestRef = firestore
          .collection('friend_requests')
          .doc(_requestId(fromUserId: currentUser.uid, toUserId: toUserId));

      final reverseRequestRef = firestore
          .collection('friend_requests')
          .doc(_requestId(fromUserId: toUserId, toUserId: currentUser.uid));

      final directRequestDoc = await directRequestRef.get();
      final reverseRequestDoc = await reverseRequestRef.get();

      if (directRequestDoc.exists &&
          directRequestDoc.data()?['status'] == FriendRequestStatus.pending) {
        setState(() {
          _message = 'Ya has enviado una solicitud a ese usuario.';
        });
        return;
      }

      if (reverseRequestDoc.exists &&
          reverseRequestDoc.data()?['status'] == FriendRequestStatus.pending) {
        setState(() {
          _message =
          'Ese usuario ya te ha enviado una solicitud. Puedes aceptarla abajo.';
        });
        return;
      }

      await directRequestRef.set({
        'fromUserId': currentUser.uid,
        'fromUsername': currentUserData['username'] ?? 'Usuario',
        'fromAvatar': currentUserData['avatar'] ?? 'owl',
        'toUserId': toUserId,
        'toUsername': toUserData['username'] ?? username,
        'toAvatar': toUserData['avatar'] ?? 'owl',
        'status': FriendRequestStatus.pending,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _usernameController.clear();

      setState(() {
        _message = 'Solicitud enviada a ${toUserData['username'] ?? username}.';
      });
    } catch (e) {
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
    if (_isLoadingAction) return;

    setState(() {
      _isLoadingAction = true;
      _message = null;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        throw Exception('No hay usuario autenticado.');
      }

      final firestore = FirebaseFirestore.instance;

      final currentUserFriendRef = firestore
          .collection('users')
          .doc(request.toUserId)
          .collection('friends')
          .doc(request.fromUserId);

      final requesterFriendRef = firestore
          .collection('users')
          .doc(request.fromUserId)
          .collection('friends')
          .doc(request.toUserId);

      final requestRef =
      firestore.collection('friend_requests').doc(request.id);

      final batch = firestore.batch();

      batch.set(currentUserFriendRef, {
        'friendId': request.fromUserId,
        'username': request.fromUsername,
        'avatar': request.fromAvatar,
        'addedAt': FieldValue.serverTimestamp(),
      });

      batch.set(requesterFriendRef, {
        'friendId': request.toUserId,
        'username': request.toUsername,
        'avatar': request.toAvatar,
        'addedAt': FieldValue.serverTimestamp(),
      });

      batch.update(requestRef, {
        'status': FriendRequestStatus.accepted,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.update(firestore.collection('users').doc(request.toUserId), {
        'friendsCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.update(firestore.collection('users').doc(request.fromUserId), {
        'friendsCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      final unlockedAchievements =
      await _achievementService.checkAndUnlockAchievements(
        userId: currentUser.uid,
      );

      if (mounted && unlockedAchievements.isNotEmpty) {
        await showDialog(
          context: context,
          builder: (_) => AchievementUnlockedDialog(
            achievements: unlockedAchievements,
          ),
        );
      }

      setState(() {
        _message = '${request.fromUsername} añadido a tus amigos.';
      });
    } catch (e) {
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
    if (_isLoadingAction) return;

    setState(() {
      _isLoadingAction = true;
      _message = null;
    });

    try {
      await FirebaseFirestore.instance
          .collection('friend_requests')
          .doc(request.id)
          .update({
        'status': FriendRequestStatus.rejected,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _message = 'Solicitud rechazada.';
      });
    } catch (e) {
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

  Future<_FriendsData> _loadFriendsData() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final firestore = FirebaseFirestore.instance;

    final requestsSnapshot = await firestore
        .collection('friend_requests')
        .where('toUserId', isEqualTo: currentUser.uid)
        .where('status', isEqualTo: FriendRequestStatus.pending)
        .get();

    final requests = requestsSnapshot.docs
        .map((doc) => FriendRequestModel.fromFirestore(doc))
        .toList();

    final friendsSnapshot = await firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('friends')
        .get();

    final friends = <FriendViewModel>[];

    for (final friendDoc in friendsSnapshot.docs) {
      final friendId = friendDoc.data()['friendId'];

      if (friendId == null || friendId is! String) {
        continue;
      }

      final userDoc = await firestore.collection('users').doc(friendId).get();
      final data = userDoc.data();

      if (data == null) {
        continue;
      }

      friends.add(
        FriendViewModel(
          id: friendId,
          username: data['username'] ?? 'Usuario',
          avatar: data['avatar'] ?? 'owl',
          points: data['points'] ?? 0,
          streak: data['streak'] ?? 0,
          league: data['league'] ?? 'Bronce',
        ),
      );
    }

    friends.sort((a, b) => b.points.compareTo(a.points));

    final pendingChallenges = await _challengeService.getPendingChallenges();

    return _FriendsData(
      requests: requests,
      friends: friends,
      pendingChallenges: pendingChallenges,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Amigos',
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
          child: FutureBuilder<_FriendsData>(
            future: _loadFriendsData(),
            builder: (context, snapshot) {
              final data = snapshot.data;

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Amigos',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Envía solicitudes, acepta amigos y compite con ellos.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                    ),
                  ),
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
                  const Text(
                    'Solicitudes recibidas',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const _LoadingCard()
                  else if (snapshot.hasError)
                    const _FriendsMessage(
                      icon: '⚠️',
                      message: 'No se pudieron cargar tus amigos.',
                    )
                  else if (data == null || data.requests.isEmpty)
                      const _FriendsMessage(
                        icon: '📭',
                        message: 'No tienes solicitudes pendientes.',
                      )
                    else
                      ...data.requests.map(
                            (request) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _FriendRequestCard(
                            request: request,
                            avatarEmoji: _avatarEmoji(request.fromAvatar),
                            onAccept: () => _acceptRequest(request),
                            onReject: () => _rejectRequest(request),
                          ),
                        ),
                      ),
                  const SizedBox(height: 24),
                  const Text(
                    'Desafíos pendientes',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const _LoadingCard()
                  else if (snapshot.hasError)
                    const _FriendsMessage(
                      icon: '⚠️',
                      message: 'No se pudieron cargar tus desafíos.',
                    )
                  else if (data == null || data.pendingChallenges.isEmpty)
                      const _FriendsMessage(
                        icon: '⚔️',
                        message: 'No tienes desafíos pendientes.',
                      )
                    else
                      ...data.pendingChallenges.map(
                            (challenge) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ChallengeCard(
                            challenge: challenge,
                            avatarEmoji: _avatarEmoji(challenge.fromAvatar),
                            onTap: () async {
                              final answered = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AnswerChallengePage(
                                    challenge: challenge,
                                  ),
                                ),
                              );

                              if (answered == true && mounted) {
                                setState(() {});
                              }
                            },
                          ),
                        ),
                      ),
                  const SizedBox(height: 24),
                  const Text(
                    'Ranking de amigos',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const _LoadingCard()
                  else if (snapshot.hasError)
                    const _FriendsMessage(
                      icon: '⚠️',
                      message: 'No se pudo cargar el ranking de amigos.',
                    )
                  else if (data == null || data.friends.isEmpty)
                      const _FriendsMessage(
                        icon: '👥',
                        message:
                        'Todavía no tienes amigos. Envía una solicitud para empezar.',
                      )
                    else
                      ...data.friends.asMap().entries.map(
                            (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _FriendCard(
                            position: entry.key + 1,
                            friend: entry.value,
                            avatarEmoji: _avatarEmoji(entry.value.avatar),
                          ),
                        ),
                      ),
                ],
              );
            },
        ),
      ),
    );
  }
}

class _FriendsData {
  final List<FriendRequestModel> requests;
  final List<FriendViewModel> friends;
  final List<ChallengeModel> pendingChallenges;

  const _FriendsData({
    required this.requests,
    required this.friends,
    required this.pendingChallenges,
  });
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
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
            ),
            decoration: InputDecoration(
              hintText: 'Nombre de usuario',
              hintStyle: const TextStyle(color: AppColors.textSecondary),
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

class FriendViewModel {
  final String id;
  final String username;
  final String avatar;
  final int points;
  final int streak;
  final String league;

  const FriendViewModel({
    required this.id,
    required this.username,
    required this.avatar,
    required this.points,
    required this.streak,
    required this.league,
  });
}

class _FriendCard extends StatelessWidget {
  final int position;
  final FriendViewModel friend;
  final String avatarEmoji;

  const _FriendCard({
    required this.position,
    required this.friend,
    required this.avatarEmoji,
  });

  String get _positionText {
    if (position == 1) return '🥇';
    if (position == 2) return '🥈';
    if (position == 3) return '🥉';

    return '#$position';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
              onPressed: () async {
                final currentUser =
                    FirebaseAuth.instance.currentUser;

                if (currentUser == null) {
                  return;
                }

                final userDoc = await FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUser.uid)
                    .get();

                final data = userDoc.data();

                if (data == null || !context.mounted) {
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SendChallengePage(
                      friendId: friend.id,
                      friendUsername: friend.username,
                      friendAvatar: friend.avatar,
                      currentUsername:
                      data['username'] ?? 'Usuario',
                      currentAvatar:
                      data['avatar'] ?? 'owl',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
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