import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_dialog.dart';
import '../models/achievement_model.dart';

class AchievementUnlockedDialog extends StatelessWidget {
  final List<AchievementModel> achievements;

  const AchievementUnlockedDialog({
    super.key,
    required this.achievements,
  });

  @override
  Widget build(BuildContext context) {
    final firstAchievement = achievements.first;
    final extraCount = achievements.length - 1;

    return AppDialog(
      type: AppDialogType.reward,
      icon: firstAchievement.icon,
      title: '¡Nuevo logro!',
      message: '${firstAchievement.title}\n\n${firstAchievement.description}',
      primaryButtonText: 'GENIAL',
      extraContent: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: AppColors.gold.withAlpha(35),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '+${firstAchievement.rewardPoints} puntos extra',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (extraCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Y $extraCount logro${extraCount > 1 ? 's' : ''} más desbloqueado${extraCount > 1 ? 's' : ''}.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}