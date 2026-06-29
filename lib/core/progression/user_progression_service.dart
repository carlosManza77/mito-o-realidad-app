import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/notifications/app_notification_service.dart';

class UserProgressionService {
  const UserProgressionService();

  static const AppNotificationService _notificationService =
  AppNotificationService();

  static const String bronzeLeague = 'Bronce';
  static const String silverLeague = 'Plata';
  static const String goldLeague = 'Oro';
  static const String diamondLeague = 'Diamante';

  static const int bronzeLeagueMinPoints = 0;
  static const int silverLeagueMinPoints = 100;
  static const int goldLeagueMinPoints = 250;
  static const int diamondLeagueMinPoints = 500;

  static const List<LeagueThreshold> leagueThresholds = [
    LeagueThreshold(name: bronzeLeague, minPoints: bronzeLeagueMinPoints),
    LeagueThreshold(name: silverLeague, minPoints: silverLeagueMinPoints),
    LeagueThreshold(name: goldLeague, minPoints: goldLeagueMinPoints),
    LeagueThreshold(name: diamondLeague, minPoints: diamondLeagueMinPoints),
  ];

  static String calculateLeague(int points) {
    if (points >= diamondLeagueMinPoints) return diamondLeague;
    if (points >= goldLeagueMinPoints) return goldLeague;
    if (points >= silverLeagueMinPoints) return silverLeague;
    return bronzeLeague;
  }

  static double calculateLeagueProgress(int points) {
    if (points >= diamondLeagueMinPoints) return 1;

    if (points >= goldLeagueMinPoints) {
      return _progressBetween(
        points: points,
        currentMin: goldLeagueMinPoints,
        nextMin: diamondLeagueMinPoints,
      );
    }

    if (points >= silverLeagueMinPoints) {
      return _progressBetween(
        points: points,
        currentMin: silverLeagueMinPoints,
        nextMin: goldLeagueMinPoints,
      );
    }

    return _progressBetween(
      points: points,
      currentMin: bronzeLeagueMinPoints,
      nextMin: silverLeagueMinPoints,
    );
  }

  static String nextLeagueText(int points) {
    if (points >= diamondLeagueMinPoints) {
      return 'Ya estás en la liga Diamante';
    }

    return '${pointsToNextLeague(points)} puntos para ${getNextLeague(points)}';
  }

  static String getNextLeague(int points) {
    if (points >= diamondLeagueMinPoints) return diamondLeague;
    if (points >= goldLeagueMinPoints) return diamondLeague;
    if (points >= silverLeagueMinPoints) return goldLeague;
    return silverLeague;
  }

  static int pointsToNextLeague(int points) {
    if (points >= diamondLeagueMinPoints) return 0;
    if (points >= goldLeagueMinPoints) return diamondLeagueMinPoints - points;
    if (points >= silverLeagueMinPoints) return goldLeagueMinPoints - points;
    return silverLeagueMinPoints - points;
  }

  static bool isAtLeastSilver(String league) {
    return league == silverLeague ||
        league == goldLeague ||
        league == diamondLeague;
  }

  static bool isAtLeastGold(String league) {
    return league == goldLeague || league == diamondLeague;
  }

  static bool isDiamond(String league) {
    return league == diamondLeague;
  }

  Future<void> addPoints({
    required String userId,
    required int points,
  }) async {
    if (points <= 0) return;

    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);

    final userDoc = await userRef.get();
    final userData = userDoc.data();

    if (userData == null) {
      throw Exception('Usuario no encontrado.');
    }

    final currentPoints = _readInt(userData['points']);
    final newPoints = currentPoints + points;

    final oldLeague = _readString(
      userData['league'],
      fallback: calculateLeague(currentPoints),
    );

    final newLeague = calculateLeague(newPoints);

    await userRef.update(_buildPointsUpdate(
      newPoints: newPoints,
      addedPoints: points,
    ));

    await _notifyLeagueUpIfNeeded(
      userId: userId,
      oldLeague: oldLeague,
      newLeague: newLeague,
    );
  }

  Future<void> processDailyResults({
    required String userId,
    required DocumentReference<Map<String, dynamic>> userAnswerRef,
    required int earnedPoints,
    required int correctAnswers,
    required int incorrectAnswers,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);

    final answerDoc = await userAnswerRef.get();
    final answerData = answerDoc.data();

    if (answerData == null) {
      throw Exception('No se encontraron las respuestas del usuario.');
    }

    if (answerData['pointsProcessed'] == true) {
      return;
    }

    final userDoc = await userRef.get();
    final userData = userDoc.data();

    if (userData == null) {
      throw Exception('Usuario no encontrado.');
    }

    final currentPoints = _readInt(userData['points']);
    final newPoints = currentPoints + earnedPoints;

    final oldLeague = _readString(
      userData['league'],
      fallback: calculateLeague(currentPoints),
    );

    final newLeague = calculateLeague(newPoints);

    final batch = firestore.batch();

    batch.update(userRef, {
      ..._buildPointsUpdate(
        newPoints: newPoints,
        addedPoints: earnedPoints,
      ),
      'correctAnswers': FieldValue.increment(correctAnswers),
      'incorrectAnswers': FieldValue.increment(incorrectAnswers),
    });

    batch.update(userAnswerRef, {
      'pointsProcessed': true,
      'pointsEarned': earnedPoints,
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'processedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    await _notifyLeagueUpIfNeeded(
      userId: userId,
      oldLeague: oldLeague,
      newLeague: newLeague,
    );
  }

  Future<void> addAchievementReward({
    required String userId,
    required int rewardPoints,
  }) async {
    await addPoints(
      userId: userId,
      points: rewardPoints,
    );
  }

  static Map<String, dynamic> _buildPointsUpdate({
    required int newPoints,
    required int addedPoints,
  }) {
    return {
      'points': newPoints,
      'weeklyPoints': FieldValue.increment(addedPoints),
      'monthlyPoints': FieldValue.increment(addedPoints),
      'league': calculateLeague(newPoints),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Future<void> _notifyLeagueUpIfNeeded({
    required String userId,
    required String oldLeague,
    required String newLeague,
  }) async {
    if (!_isLeagueUpgrade(oldLeague: oldLeague, newLeague: newLeague)) {
      return;
    }

    await _notificationService.createNotification(
      userId: userId,
      type: 'league_up',
      title: '¡Has subido de liga! 💎',
      message: 'Nueva liga: $newLeague. Sigue así.',
      route: 'ranking',
      relatedId: newLeague,
      notificationId: 'league_up_$newLeague',
    );
  }

  static bool _isLeagueUpgrade({
    required String oldLeague,
    required String newLeague,
  }) {
    return _leagueRank(newLeague) > _leagueRank(oldLeague);
  }

  static int _leagueRank(String league) {
    switch (league) {
      case diamondLeague:
        return 4;
      case goldLeague:
        return 3;
      case silverLeague:
        return 2;
      case bronzeLeague:
      default:
        return 1;
    }
  }

  static double _progressBetween({
    required int points,
    required int currentMin,
    required int nextMin,
  }) {
    final range = nextMin - currentMin;

    if (range <= 0) return 1;

    final progress = (points - currentMin) / range;

    return progress.clamp(0, 1).toDouble();
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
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
}

class LeagueThreshold {
  final String name;
  final int minPoints;

  const LeagueThreshold({
    required this.name,
    required this.minPoints,
  });
}