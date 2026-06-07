class AchievementModel {
  final String id;
  final String title;
  final String description;
  final String icon;
  final int rewardPoints;
  final String type;

  const AchievementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.rewardPoints,
    required this.type,
  });
}

class AchievementType {
  static const String points = 'points';
  static const String streak = 'streak';
  static const String friends = 'friends';
  static const String challenges = 'challenges';
  static const String league = 'league';

  const AchievementType._();
}