import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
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

    return AlertDialog(
      backgroundColor: const Color(0xFF161B22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
      ),
      title: const Text(
        '¡Nuevo logro! 🎉',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 26,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            firstAchievement.icon,
            style: const TextStyle(fontSize: 76),
          ),
          const SizedBox(height: 12),
          Text(
            firstAchievement.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            firstAchievement.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '+${firstAchievement.rewardPoints} puntos extra',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 17,
              fontWeight: FontWeight.bold,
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
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'GENIAL',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}