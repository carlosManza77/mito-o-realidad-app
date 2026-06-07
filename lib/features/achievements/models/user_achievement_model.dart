import 'package:cloud_firestore/cloud_firestore.dart';

class UserAchievementModel {
  final String achievementId;
  final DateTime? unlockedAt;

  const UserAchievementModel({
    required this.achievementId,
    required this.unlockedAt,
  });

  factory UserAchievementModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    return UserAchievementModel(
      achievementId: data?['achievementId'] ?? document.id,
      unlockedAt: _toDateTime(data?['unlockedAt']),
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}