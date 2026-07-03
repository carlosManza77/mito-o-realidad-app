import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';

class CompetitionProgressCard extends StatelessWidget {
  final int currentPosition;
  final int totalPlayers;
  final int currentPoints;
  final int nextPositionPoints;
  final String seasonName;
  final int pointsToTop10;
  final int percentileBetterThan;
  final String leagueName;
  final String leagueEmoji;

  const CompetitionProgressCard({
    super.key,
    required this.currentPosition,
    required this.totalPlayers,
    required this.currentPoints,
    required this.nextPositionPoints,
    required this.seasonName,
    required this.pointsToTop10,
    required this.percentileBetterThan,
    required this.leagueName,
    required this.leagueEmoji,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotalPlayers = totalPlayers <= 0 ? 1 : totalPlayers;
    final remaining = (nextPositionPoints - currentPoints).clamp(0, 999999);

    final target = nextPositionPoints <= currentPoints
        ? currentPoints + 1
        : nextPositionPoints;

    final progress = target <= 0 ? 0.0 : (currentPoints / target).clamp(0.0, 1.0);

    return AppCard(
      type: AppCardType.reward,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            seasonName.isEmpty ? 'Temporada activa' : seasonName,
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$leagueEmoji Liga $leagueName',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '#$currentPosition de $safeTotalPlayers',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 34,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$currentPoints puntos de temporada',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            remaining == 0
                ? 'Vas liderando tu siguiente objetivo'
                : '$remaining puntos para subir una posición',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pointsToTop10 <= 0
                ? 'Ya estás dentro del Top 10'
                : '$pointsToTop10 puntos para entrar en el Top 10',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            percentileBetterThan <= 0
                ? 'Empieza a competir para subir posiciones'
                : 'Vas por delante del $percentileBetterThan% de jugadores',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}