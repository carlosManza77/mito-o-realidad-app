import 'models/achievement_model.dart';

class AchievementDefinitions {
  static const List<AchievementModel> achievements = [
    AchievementModel(
      id: 'first_points',
      title: 'Primeros pasos',
      description: 'Consigue tus primeros puntos.',
      icon: '⭐',
      rewardPoints: 5,
      type: AchievementType.points,
    ),

    AchievementModel(
      id: '100_points',
      title: 'Centenario',
      description: 'Alcanza 100 puntos.',
      icon: '💯',
      rewardPoints: 10,
      type: AchievementType.points,
    ),

    AchievementModel(
      id: '500_points',
      title: 'Leyenda',
      description: 'Alcanza 500 puntos.',
      icon: '👑',
      rewardPoints: 25,
      type: AchievementType.points,
    ),

    AchievementModel(
      id: 'first_friend',
      title: 'No estás solo',
      description: 'Consigue tu primer amigo.',
      icon: '👥',
      rewardPoints: 10,
      type: AchievementType.friends,
    ),

    AchievementModel(
      id: '10_friends',
      title: 'Popular',
      description: 'Consigue 10 amigos.',
      icon: '🤝',
      rewardPoints: 20,
      type: AchievementType.friends,
    ),

    AchievementModel(
      id: 'first_challenge_win',
      title: 'Gladiador',
      description: 'Gana tu primer desafío.',
      icon: '⚔️',
      rewardPoints: 15,
      type: AchievementType.challenges,
    ),

    AchievementModel(
      id: '5_challenge_wins',
      title: 'Invencible',
      description: 'Gana 5 desafíos.',
      icon: '🏆',
      rewardPoints: 25,
      type: AchievementType.challenges,
    ),

    AchievementModel(
      id: '7_day_streak',
      title: 'Constante',
      description: 'Consigue una racha de 7 días.',
      icon: '🔥',
      rewardPoints: 20,
      type: AchievementType.streak,
    ),

    AchievementModel(
      id: 'silver_league',
      title: 'Liga Plata',
      description: 'Asciende a Plata.',
      icon: '🥈',
      rewardPoints: 15,
      type: AchievementType.league,
    ),

    AchievementModel(
      id: 'gold_league',
      title: 'Liga Oro',
      description: 'Asciende a Oro.',
      icon: '🥇',
      rewardPoints: 25,
      type: AchievementType.league,
    ),

    AchievementModel(
      id: 'diamond_league',
      title: 'Liga Diamante',
      description: 'Asciende a Diamante.',
      icon: '💎',
      rewardPoints: 50,
      type: AchievementType.league,
    ),
  ];

  static AchievementModel? findById(String id) {
    try {
      return achievements.firstWhere(
            (achievement) => achievement.id == id,
      );
    } catch (_) {
      return null;
    }
  }
}