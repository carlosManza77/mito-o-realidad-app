import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../ranking_service.dart';

class MyPositionCard extends StatelessWidget {
  final RankingData ranking;

  const MyPositionCard({
    super.key,
    required this.ranking,
  });

  @override
  Widget build(BuildContext context) {
    final user = ranking.currentUser;

    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.gold.withAlpha(120),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '👑',
                style: TextStyle(fontSize: 26),
              ),
              const SizedBox(width: 10),
              Text(
                ranking.isWeekly
                    ? 'Tu posición semanal'
                    : 'Tu posición global',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Text(
            '#${ranking.currentPosition}',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 40,
              fontWeight: FontWeight.w900,
            ),
          ),

          Text(
            ranking.isWeekly
                ? 'Clasificación de esta semana'
                : 'Ranking mundial',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              _Stat(
                emoji: '🔥',
                value: '${user.streak}',
                label: 'Racha',
              ),
              const SizedBox(width: 18),
              _Stat(
                emoji: '⭐',
                value: '${user.score}',
                label: ranking.scoreLabel,
              ),
            ],
          ),

          const SizedBox(height: 18),

          Text(
            user.league,
            style: const TextStyle(
              color: AppColors.gold,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),

          const SizedBox(height: 18),

          if (ranking.pointsToNextTarget != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                ranking.isWeekly
                    ? '🎯 Solo te faltan ${ranking.pointsToNextTarget} ${ranking.scoreLabel} para superar a ${ranking.nextTarget!.username} esta semana.'
                    : '🎯 Solo te faltan ${ranking.pointsToNextTarget} puntos para superar a ${ranking.nextTarget!.username}.',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                ranking.isWeekly
                    ? '🏆 ¡Vas primero esta semana!'
                    : '🏆 ¡Eres el jugador número 1 del ranking!',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;

  const _Stat({
    required this.emoji,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}