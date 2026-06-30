import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/progression/user_progression_service.dart';
import '../notifications/app_notification_service.dart';
import 'achievement_definitions.dart';
import 'achievement_progress.dart';
import 'models/achievement_model.dart';

class AchievementService {
  const AchievementService();

  static const AppNotificationService _notificationService =
  AppNotificationService();

  Future<List<AchievementProgress>> loadAchievementProgress({
    required String userId,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);
    final achievementsRef = userRef.collection('achievements');

    final userDoc = await userRef.get();
    final userData = userDoc.data();

    if (userData == null) {
      return [];
    }

    final unlockedSnapshot = await achievementsRef.get();
    final unlockedIds = unlockedSnapshot.docs.map((doc) => doc.id).toSet();

    return AchievementDefinitions.achievements.map((achievement) {
      final targetValue = _targetValueFor(achievement);
      final currentValue = _currentValueFor(
        achievement: achievement,
        userData: userData,
      );

      return AchievementProgress(
        achievement: achievement,
        unlocked: unlockedIds.contains(achievement.id),
        currentValue: currentValue.clamp(0, targetValue).toInt(),
        targetValue: targetValue,
      );
    }).toList();
  }

  Future<List<AchievementModel>> checkAndUnlockAchievements({
    required String userId,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);
    final achievementsRef = userRef.collection('achievements');

    final userDoc = await userRef.get();
    final userData = userDoc.data();

    if (userData == null) {
      return [];
    }

    final unlockedSnapshot = await achievementsRef.get();
    final alreadyUnlockedIds = unlockedSnapshot.docs.map((doc) => doc.id).toSet();

    final unlockedAchievements = <AchievementModel>[];

    var simulatedPoints = _readInt(userData['points']);
    var simulatedLeague = userData['league'] as String? ??
        UserProgressionService.calculateLeague(simulatedPoints);

    var totalRewardPoints = 0;

    for (final achievement in AchievementDefinitions.achievements) {
      if (alreadyUnlockedIds.contains(achievement.id)) {
        continue;
      }

      final simulatedUserData = <String, dynamic>{
        ...userData,
        'points': simulatedPoints,
        'league': simulatedLeague,
      };

      final shouldUnlock = _isAchievementUnlocked(
        achievement,
        simulatedUserData,
      );

      if (!shouldUnlock) {
        continue;
      }

      unlockedAchievements.add(achievement);
      totalRewardPoints += achievement.rewardPoints;
      simulatedPoints += achievement.rewardPoints;
      simulatedLeague = UserProgressionService.calculateLeague(simulatedPoints);
    }

    if (unlockedAchievements.isEmpty) {
      return [];
    }

    final batch = firestore.batch();

    for (final achievement in unlockedAchievements) {
      batch.set(achievementsRef.doc(achievement.id), {
        'achievementId': achievement.id,
        'title': achievement.title,
        'description': achievement.description,
        'icon': achievement.icon,
        'rewardPoints': achievement.rewardPoints,
        'type': achievement.type,
        'seen': false,
        'unlockedAt': FieldValue.serverTimestamp(),
      });
    }

    if (totalRewardPoints > 0) {
      batch.update(userRef, {
        'points': simulatedPoints,
        'weeklyPoints': FieldValue.increment(totalRewardPoints),
        'monthlyPoints': FieldValue.increment(totalRewardPoints),
        'league': UserProgressionService.calculateLeague(simulatedPoints),
        'unseenAchievementsCount': FieldValue.increment(
          unlockedAchievements.length,
        ),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    for (final achievement in unlockedAchievements) {
      await _notificationService.createNotification(
        userId: userId,
        type: 'achievement_unlocked',
        title: 'Logro desbloqueado 🏆',
        message:
        '${achievement.icon} ${achievement.title} · +${achievement.rewardPoints} puntos',
        route: 'profile',
        relatedId: achievement.id,
        notificationId: 'achievement_unlocked_${achievement.id}',
      );
    }

    return unlockedAchievements;
  }

  Future<void> markAchievementsAsSeen({
    required String userId,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);
    final achievementsSnapshot = await userRef.collection('achievements').get();

    final batch = firestore.batch();

    for (final doc in achievementsSnapshot.docs) {
      if (doc.data()['seen'] == false) {
        batch.update(doc.reference, {
          'seen': true,
          'seenAt': FieldValue.serverTimestamp(),
        });
      }
    }

    batch.set(
      userRef,
      {
        'unseenAchievementsCount': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  bool _isAchievementUnlocked(
      AchievementModel achievement,
      Map<String, dynamic> userData,
      ) {
    final currentValue = _currentValueFor(
      achievement: achievement,
      userData: userData,
    );

    final targetValue = _targetValueFor(achievement);

    return currentValue >= targetValue;
  }

  int _targetValueFor(AchievementModel achievement) {
    switch (achievement.id) {
      case 'first_points':
        return 1;
      case '100_points':
        return 100;
      case '500_points':
        return 500;
      case 'first_friend':
        return 1;
      case '10_friends':
        return 10;
      case 'first_challenge_win':
        return 1;
      case '5_challenge_wins':
        return 5;
      case '7_day_streak':
        return 7;
      case 'silver_league':
        return 1;
      case 'gold_league':
        return 1;
      case 'diamond_league':
        return 1;
      default:
        return 1;
    }
  }

  int _currentValueFor({
    required AchievementModel achievement,
    required Map<String, dynamic> userData,
  }) {
    final points = _readInt(userData['points']);
    final friendsCount = _readInt(userData['friendsCount']);
    final challengesWon = _readInt(userData['challengesWon']);
    final streak = _readInt(userData['streak']);
    final league = userData['league'] as String? ??
        UserProgressionService.calculateLeague(points);

    switch (achievement.id) {
      case 'first_points':
      case '100_points':
      case '500_points':
        return points;
      case 'first_friend':
      case '10_friends':
        return friendsCount;
      case 'first_challenge_win':
      case '5_challenge_wins':
        return challengesWon;
      case '7_day_streak':
        return streak;
      case 'silver_league':
        return UserProgressionService.isAtLeastSilver(league) ? 1 : 0;
      case 'gold_league':
        return UserProgressionService.isAtLeastGold(league) ? 1 : 0;
      case 'diamond_league':
        return UserProgressionService.isDiamond(league) ? 1 : 0;
      default:
        return 0;
    }
  }

  int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}