import 'package:cloud_firestore/cloud_firestore.dart';

import 'achievement_definitions.dart';
import 'models/achievement_model.dart';

class AchievementService {
  const AchievementService();

  Future<List<AchievementModel>> checkAndUnlockAchievements({
    required String userId,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);
    final achievementsRef = userRef.collection('achievements');

    final unlocked = <AchievementModel>[];

    await firestore.runTransaction((transaction) async {
      final userDoc = await transaction.get(userRef);
      final userData = userDoc.data();

      if (userData == null) {
        return;
      }

      for (final achievement in AchievementDefinitions.achievements) {
        final achievementRef = achievementsRef.doc(achievement.id);
        final achievementDoc = await transaction.get(achievementRef);

        if (achievementDoc.exists) {
          continue;
        }

        if (_isAchievementUnlocked(achievement, userData)) {
          transaction.set(achievementRef, {
            'achievementId': achievement.id,
            'title': achievement.title,
            'description': achievement.description,
            'icon': achievement.icon,
            'rewardPoints': achievement.rewardPoints,
            'type': achievement.type,
            'unlockedAt': FieldValue.serverTimestamp(),
          });

          transaction.update(userRef, {
            'points': FieldValue.increment(achievement.rewardPoints),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          unlocked.add(achievement);
        }
      }
    });

    return unlocked;
  }

  bool _isAchievementUnlocked(
      AchievementModel achievement,
      Map<String, dynamic> userData,
      ) {
    final points = userData['points'] ?? 0;
    final friendsCount = userData['friendsCount'] ?? 0;
    final challengesWon = userData['challengesWon'] ?? 0;
    final streak = userData['streak'] ?? 0;
    final league = userData['league'] ?? 'Bronce';

    switch (achievement.id) {
      case 'first_points':
        return points > 0;
      case '100_points':
        return points >= 100;
      case '500_points':
        return points >= 500;
      case 'first_friend':
        return friendsCount >= 1;
      case '10_friends':
        return friendsCount >= 10;
      case 'first_challenge_win':
        return challengesWon >= 1;
      case '5_challenge_wins':
        return challengesWon >= 5;
      case '7_day_streak':
        return streak >= 7;
      case 'silver_league':
        return league == 'Plata' || league == 'Oro' || league == 'Diamante';
      case 'gold_league':
        return league == 'Oro' || league == 'Diamante';
      case 'diamond_league':
        return league == 'Diamante';
      default:
        return false;
    }
  }
}