import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../challenges/challenge_service.dart';
import '../challenges/models/challenge_model.dart';
import '../notifications/app_notification_service.dart';
import 'models/friend_request_model.dart';

class FriendService {
  const FriendService();

  static const AppNotificationService _notificationService =
  AppNotificationService();

  static const ChallengeService _challengeService = ChallengeService();

  Future<FriendsData> loadFriendsData() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final firestore = FirebaseFirestore.instance;
    final currentUserRef = firestore.collection('users').doc(currentUser.uid);
    final currentUserDoc = await currentUserRef.get();
    final currentUserData = currentUserDoc.data();

    if (currentUserData == null) {
      throw Exception('No se pudo cargar el perfil.');
    }

    final requestsSnapshot = await firestore
        .collection('friend_requests')
        .where('toUserId', isEqualTo: currentUser.uid)
        .where('status', isEqualTo: FriendRequestStatus.pending)
        .get();

    final requests = requestsSnapshot.docs
        .map((doc) => FriendRequestModel.fromFirestore(doc))
        .toList();

    final friendsSnapshot = await currentUserRef.collection('friends').get();

    final friends = <FriendViewModel>[];

    for (final friendDoc in friendsSnapshot.docs) {
      final friendId = friendDoc.data()['friendId'];

      if (friendId is! String || friendId.isEmpty) {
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
          username: _readString(data['username'], fallback: 'Usuario'),
          avatar: _readString(data['avatar'], fallback: 'owl'),
          points: _readInt(data['points']),
          streak: _readInt(data['streak']),
          league: _readString(data['league'], fallback: 'Bronce'),
        ),
      );
    }

    friends.sort((a, b) => b.points.compareTo(a.points));

    final pendingChallenges = await _challengeService.getPendingChallenges();

    return FriendsData(
      currentUserId: currentUser.uid,
      currentUsername: _readString(
        currentUserData['username'],
        fallback: 'Usuario',
      ),
      currentAvatar: _readString(
        currentUserData['avatar'],
        fallback: 'owl',
      ),
      requests: requests,
      friends: friends,
      pendingChallenges: pendingChallenges,
    );
  }

  Future<FriendshipStatusData> loadFriendshipStatusData() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final firestore = FirebaseFirestore.instance;
    final currentUserRef = firestore.collection('users').doc(currentUser.uid);
    final currentUserDoc = await currentUserRef.get();
    final friendsSnapshot = await currentUserRef.collection('friends').get();

    final friendIds = friendsSnapshot.docs
        .map((doc) => doc.data()['friendId'])
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    final sentRequestsSnapshot = await firestore
        .collection('friend_requests')
        .where('fromUserId', isEqualTo: currentUser.uid)
        .where('status', isEqualTo: FriendRequestStatus.pending)
        .get();

    final sentRequestUserIds = sentRequestsSnapshot.docs
        .map((doc) => doc.data()['toUserId'])
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    final receivedRequestsSnapshot = await firestore
        .collection('friend_requests')
        .where('toUserId', isEqualTo: currentUser.uid)
        .where('status', isEqualTo: FriendRequestStatus.pending)
        .get();

    final receivedRequestUserIds = receivedRequestsSnapshot.docs
        .map((doc) => doc.data()['fromUserId'])
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    return FriendshipStatusData(
      currentUserId: currentUser.uid,
      currentUsername: _readString(
        currentUserDoc.data()?['username'],
        fallback: 'Usuario',
      ),
      currentAvatar: _readString(
        currentUserDoc.data()?['avatar'],
        fallback: 'owl',
      ),
      friendIds: friendIds,
      sentRequestUserIds: sentRequestUserIds,
      receivedRequestUserIds: receivedRequestUserIds,
    );
  }

  Future<String> sendFriendRequest({
    required String username,
  }) async {
    final cleanUsername = username.trim();

    if (cleanUsername.length < 3) {
      throw FriendActionException('Escribe al menos 3 caracteres.');
    }

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw FriendActionException('No hay usuario autenticado.');
    }

    final firestore = FirebaseFirestore.instance;
    final normalizedUsername = cleanUsername.toLowerCase();

    final usernameDoc =
    await firestore.collection('usernames').doc(normalizedUsername).get();

    if (!usernameDoc.exists) {
      throw FriendActionException('No existe ningún usuario con ese nombre.');
    }

    final toUserId = usernameDoc.data()?['uid'];

    if (toUserId is! String || toUserId.isEmpty) {
      throw FriendActionException('Usuario inválido.');
    }

    return sendFriendRequestToUser(
      toUserId: toUserId,
      fallbackUsername: cleanUsername,
    );
  }

  Future<String> sendFriendRequestToUser({
    required String toUserId,
    required String fallbackUsername,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw FriendActionException('No hay usuario autenticado.');
    }

    if (toUserId == currentUser.uid) {
      throw FriendActionException('No puedes enviarte una solicitud a ti mismo.');
    }

    final firestore = FirebaseFirestore.instance;
    final currentUserRef = firestore.collection('users').doc(currentUser.uid);
    final toUserRef = firestore.collection('users').doc(toUserId);

    final existingFriend =
    await currentUserRef.collection('friends').doc(toUserId).get();

    if (existingFriend.exists) {
      throw FriendActionException('Ese usuario ya está en tu lista de amigos.');
    }

    final currentUserDoc = await currentUserRef.get();
    final toUserDoc = await toUserRef.get();

    final currentUserData = currentUserDoc.data();
    final toUserData = toUserDoc.data();

    if (currentUserData == null || toUserData == null) {
      throw FriendActionException('No se pudo cargar el perfil.');
    }

    final directRequestRef = firestore.collection('friend_requests').doc(
      _requestId(
        fromUserId: currentUser.uid,
        toUserId: toUserId,
      ),
    );

    final reverseRequestRef = firestore.collection('friend_requests').doc(
      _requestId(
        fromUserId: toUserId,
        toUserId: currentUser.uid,
      ),
    );

    final directRequestDoc = await directRequestRef.get();
    final reverseRequestDoc = await reverseRequestRef.get();

    if (directRequestDoc.exists &&
        directRequestDoc.data()?['status'] == FriendRequestStatus.pending) {
      throw FriendActionException('Ya has enviado una solicitud a ese usuario.');
    }

    if (reverseRequestDoc.exists &&
        reverseRequestDoc.data()?['status'] == FriendRequestStatus.pending) {
      throw FriendActionException(
        'Ese usuario ya te ha enviado una solicitud. Puedes aceptarla abajo.',
      );
    }

    final fromUsername = _readString(
      currentUserData['username'],
      fallback: 'Usuario',
    );

    final toUsername = _readString(
      toUserData['username'],
      fallback: fallbackUsername,
    );

    await directRequestRef.set({
      'fromUserId': currentUser.uid,
      'fromUsername': fromUsername,
      'fromAvatar': _readString(
        currentUserData['avatar'],
        fallback: 'owl',
      ),
      'toUserId': toUserId,
      'toUsername': toUsername,
      'toAvatar': _readString(
        toUserData['avatar'],
        fallback: 'owl',
      ),
      'status': FriendRequestStatus.pending,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _notificationService.createNotification(
      userId: toUserId,
      type: 'friend_request',
      title: 'Nueva solicitud de amistad',
      message: '$fromUsername quiere ser tu amigo.',
      route: 'friends',
      relatedId: currentUser.uid,
      notificationId: 'friend_request_${currentUser.uid}',
    );

    return 'Solicitud enviada a $toUsername.';
  }

  Future<String> acceptRequest({
    required FriendRequestModel request,
  }) async {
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

    final requestRef = firestore.collection('friend_requests').doc(request.id);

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

    await _notificationService.createNotification(
      userId: request.fromUserId,
      type: 'friend_accepted',
      title: 'Solicitud aceptada',
      message: '${request.toUsername} ahora es tu amigo.',
      route: 'friends',
      relatedId: request.toUserId,
      notificationId: 'friend_accepted_${request.toUserId}',
    );

    return '${request.fromUsername} añadido a tus amigos.';
  }

  Future<String> rejectRequest({
    required FriendRequestModel request,
  }) async {
    await FirebaseFirestore.instance
        .collection('friend_requests')
        .doc(request.id)
        .update({
      'status': FriendRequestStatus.rejected,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return 'Solicitud rechazada.';
  }

  String _requestId({
    required String fromUserId,
    required String toUserId,
  }) {
    return '${fromUserId}_$toUserId';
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
}

class FriendsData {
  final String currentUserId;
  final String currentUsername;
  final String currentAvatar;
  final List<FriendRequestModel> requests;
  final List<FriendViewModel> friends;
  final List<ChallengeModel> pendingChallenges;

  const FriendsData({
    required this.currentUserId,
    required this.currentUsername,
    required this.currentAvatar,
    required this.requests,
    required this.friends,
    required this.pendingChallenges,
  });
}

class FriendshipStatusData {
  final String currentUserId;
  final String currentUsername;
  final String currentAvatar;

  final Set<String> friendIds;
  final Set<String> sentRequestUserIds;
  final Set<String> receivedRequestUserIds;

  const FriendshipStatusData({
    required this.currentUserId,
    required this.currentUsername,
    required this.currentAvatar,
    required this.friendIds,
    required this.sentRequestUserIds,
    required this.receivedRequestUserIds,
  });

  RankingFriendshipStatus statusFor(String userId) {
    if (userId == currentUserId) return RankingFriendshipStatus.currentUser;
    if (friendIds.contains(userId)) return RankingFriendshipStatus.friend;
    if (sentRequestUserIds.contains(userId)) {
      return RankingFriendshipStatus.requestSent;
    }
    if (receivedRequestUserIds.contains(userId)) {
      return RankingFriendshipStatus.requestReceived;
    }

    return RankingFriendshipStatus.none;
  }
}

enum RankingFriendshipStatus {
  currentUser,
  friend,
  requestSent,
  requestReceived,
  none,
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

class FriendActionException implements Exception {
  final String message;

  const FriendActionException(this.message);

  @override
  String toString() => message;
}