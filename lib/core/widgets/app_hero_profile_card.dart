import 'package:flutter/material.dart';

import '../../core/progression/user_progression_service.dart';
import '../theme/app_colors.dart';
import 'app_card.dart';
import 'app_progress_bar.dart';

class AppHeroProfileCard extends StatelessWidget {
  final String username;
  final String avatar;
  final String league;
  final int elo;
  final int points;
  final double progress;
  final String nextLeagueText;
  final VoidCallback? onTap;

  const AppHeroProfileCard({
    super.key,
    required this.username,
    required this.avatar,
    required this.league,
    required this.elo,
    required this.points,
    required this.progress,
    required this.nextLeagueText,
    this.onTap,
  });

  String get _leagueIcon {
    switch (league) {
      case UserProgressionService.silverLeague:
        return '🥈';
      case UserProgressionService.goldLeague:
        return '🥇';
      case UserProgressionService.diamondLeague:
        return '💎';
      default:
        return '🥉';
    }
  }

  Color get _leagueColor {
    switch (league) {
      case UserProgressionService.diamondLeague:
        return Colors.cyanAccent;
      case UserProgressionService.goldLeague:
        return AppColors.gold;
      case UserProgressionService.silverLeague:
        return Colors.blueGrey.shade100;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.clamp(0.0, 1.0).toDouble();

    return AppCard(
      type: AppCardType.highlighted,
      showShadow: true,
      padding: const EdgeInsets.all(22),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                scale: 1.05,
                child: Text(
                  avatar,
                  style: const TextStyle(fontSize: 58),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _leagueColor.withAlpha(35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$_leagueIcon $league · ELO $elo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _leagueColor,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            nextLeagueText,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          AppProgressBar(
            value: safeProgress,
            height: 14,
            color: _leagueColor,
            showGlow: true,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '$points puntos',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                '${(safeProgress * 100).round()}%',
                style: TextStyle(
                  color: _leagueColor,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}