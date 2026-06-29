import 'models/achievement_model.dart';

class AchievementProgress {
  final AchievementModel achievement;
  final bool unlocked;
  final int currentValue;
  final int targetValue;

  const AchievementProgress({
    required this.achievement,
    required this.unlocked,
    required this.currentValue,
    required this.targetValue,
  });

  double get progress {
    if (unlocked) return 1;

    if (targetValue <= 0) return 0;

    return (currentValue / targetValue).clamp(0, 1).toDouble();
  }

  String get progressText {
    if (unlocked) {
      return 'Completado';
    }

    return '$currentValue / $targetValue';
  }
}