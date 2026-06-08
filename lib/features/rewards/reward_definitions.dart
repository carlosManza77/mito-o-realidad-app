import 'models/reward_model.dart';

class RewardDefinitions {
  static const List<RewardModel> starterRewards = [

    RewardModel(
      id: 'bronze_bonus',
      title: 'Primer impulso',
      description: 'Has encontrado un pequeño cofre.',
      icon: '🎁',
      points: 25,
      type: RewardType.points,
    ),

    RewardModel(
      id: 'streak_bonus',
      title: 'Racha caliente',
      description: 'Recompensa especial por mantener tu racha.',
      icon: '🔥',
      points: 50,
      type: RewardType.points,
    ),

    RewardModel(
      id: 'myth_hunter',
      title: 'Cazador de mitos',
      description: 'Nuevo título desbloqueado.',
      icon: '🏆',
      points: 0,
      type: RewardType.title,
    ),

    RewardModel(
      id: 'nova_frame',
      title: 'Marco Nova',
      description: 'Marco especial inspirado en Nova.',
      icon: '✨',
      points: 0,
      type: RewardType.avatarFrame,
    ),

    RewardModel(
      id: 'mythos_avatar',
      title: 'Avatar Mythos',
      description: 'Avatar exclusivo desbloqueado.',
      icon: '🔮',
      points: 0,
      type: RewardType.avatar,
    ),
  ];

  const RewardDefinitions._();
}