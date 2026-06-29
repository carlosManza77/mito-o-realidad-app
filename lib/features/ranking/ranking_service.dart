import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RankingService {
  const RankingService();

  static const int defaultLimit = 20;

  Future<RankingData> loadGlobalRanking({
    int limit = defaultLimit,
  }) async {
    return _loadRanking(
      orderField: 'points',
      limit: limit,
    );
  }

  Future<RankingData> loadWeeklyRanking({
    int limit = defaultLimit,
  }) async {
    return _loadRanking(
      orderField: 'weeklyPoints',
      limit: limit,
    );
  }

  Future<RankingData> _loadRanking({
    required String orderField,
    required int limit,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final firestore = FirebaseFirestore.instance;

    final rankingSnapshot = await firestore
        .collection('users')
        .orderBy(orderField, descending: true)
        .limit(limit)
        .get();

    final topUsers = rankingSnapshot.docs
        .map((doc) => RankingUser.fromFirestore(doc, scoreField: orderField))
        .toList();

    final currentUserDoc =
    await firestore.collection('users').doc(currentUser.uid).get();

    if (!currentUserDoc.exists) {
      throw Exception('No existe el perfil del usuario actual.');
    }

    final currentRankingUser = RankingUser.fromFirestore(
      currentUserDoc,
      scoreField: orderField,
    );

    final usersAboveSnapshot = await firestore
        .collection('users')
        .where(orderField, isGreaterThan: currentRankingUser.score)
        .count()
        .get();

    final currentPosition = (usersAboveSnapshot.count ?? 0) + 1;

    RankingUser? nextTarget;

    final usersAbove = topUsers
        .where((user) => user.score > currentRankingUser.score)
        .toList();

    if (usersAbove.isNotEmpty) {
      nextTarget = usersAbove.last;
    }

    final currentUserIsInTop =
    topUsers.any((user) => user.id == currentUser.uid);

    return RankingData(
      topUsers: topUsers,
      currentUser: currentRankingUser,
      currentPosition: currentPosition,
      currentUserIsInTop: currentUserIsInTop,
      nextTarget: nextTarget,
      rankingType: orderField == 'weeklyPoints'
          ? RankingType.weekly
          : RankingType.global,
    );
  }
}

enum RankingType {
  global,
  weekly,
}

class RankingData {
  final List<RankingUser> topUsers;
  final RankingUser currentUser;
  final int currentPosition;
  final bool currentUserIsInTop;
  final RankingUser? nextTarget;
  final RankingType rankingType;

  const RankingData({
    required this.topUsers,
    required this.currentUser,
    required this.currentPosition,
    required this.currentUserIsInTop,
    required this.nextTarget,
    required this.rankingType,
  });

  bool get isWeekly => rankingType == RankingType.weekly;

  String get title => isWeekly ? 'Ranking semanal' : 'Ranking global';

  String get subtitle => isWeekly
      ? 'Compite por el podio antes de que termine la semana.'
      : 'Compite, descubre jugadores y añade amigos para retarlos.';

  String get scoreLabel => isWeekly ? 'pts esta semana' : 'pts';

  int? get pointsToNextTarget {
    if (nextTarget == null) return null;

    final difference = nextTarget!.score - currentUser.score + 1;

    if (difference <= 0) return null;

    return difference;
  }
}

class RankingUser {
  final String id;
  final String username;
  final String avatar;
  final int points;
  final int weeklyPoints;
  final int score;
  final int streak;
  final String league;
  final String lastPlayedGameDay;

  const RankingUser({
    required this.id,
    required this.username,
    required this.avatar,
    required this.points,
    required this.weeklyPoints,
    required this.score,
    required this.streak,
    required this.league,
    required this.lastPlayedGameDay,
  });

  factory RankingUser.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document, {
        required String scoreField,
      }) {
    final data = document.data();

    if (data == null) {
      throw Exception('Usuario de ranking inválido.');
    }

    final points = _readInt(data['points']);
    final weeklyPoints = _readInt(data['weeklyPoints']);

    return RankingUser(
      id: document.id,
      username: _readString(data['username'], fallback: 'Usuario'),
      avatar: _readString(data['avatar'], fallback: 'owl'),
      points: points,
      weeklyPoints: weeklyPoints,
      score: scoreField == 'weeklyPoints' ? weeklyPoints : points,
      streak: _readInt(data['streak']),
      league: _readString(data['league'], fallback: 'Bronce'),
      lastPlayedGameDay: _readString(
        data['lastPlayedGameDay'],
        fallback: '',
      ),
    );
  }

  bool hasPlayedToday(String todayGameDay) {
    return lastPlayedGameDay == todayGameDay;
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