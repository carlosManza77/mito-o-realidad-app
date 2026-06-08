class RewardModel {
  final String id;
  final String title;
  final String description;
  final String icon;
  final int points;
  final String type;

  const RewardModel({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.points,
    required this.type,
  });
}

class RewardType {
  static const String points = 'points';
  static const String avatar = 'avatar';
  static const String avatarFrame = 'avatar_frame';
  static const String title = 'title';
  static const String chest = 'chest';

  const RewardType._();
}