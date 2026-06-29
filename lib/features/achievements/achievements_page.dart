import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_progress_bar.dart';
import '../../core/widgets/app_screen.dart';
import 'achievement_progress.dart';
import 'achievement_service.dart';

class AchievementsPage extends StatefulWidget {
  const AchievementsPage({super.key});

  @override
  State<AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<AchievementsPage> {
  static const AchievementService _achievementService = AchievementService();

  late Future<List<AchievementProgress>> _achievementsFuture;

  @override
  void initState() {
    super.initState();
    _achievementsFuture = _loadAchievements();
  }

  Future<List<AchievementProgress>> _loadAchievements() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final achievements = await _achievementService.loadAchievementProgress(
      userId: user.uid,
    );

    await _achievementService.markAchievementsAsSeen(
      userId: user.uid,
    );

    return achievements;
  }

  Future<void> _refreshAchievements() async {
    setState(() {
      _achievementsFuture = _loadAchievements();
    });

    await _achievementsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Logros',
      child: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: const Color(0xFF161B22),
        onRefresh: _refreshAchievements,
        child: FutureBuilder<List<AchievementProgress>>(
          future: _achievementsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            if (snapshot.hasError) {
              return AppEmptyState(
                icon: '⚠️',
                title: 'No se pudieron cargar los logros',
                message: 'Inténtalo de nuevo en unos segundos.',
                buttonText: 'REINTENTAR',
                onButtonTap: _refreshAchievements,
              );
            }

            final achievements = snapshot.data ?? [];

            if (achievements.isEmpty) {
              return const AppEmptyState(
                icon: '🏆',
                title: 'Todavía no hay logros',
                message: 'Cuando desbloquees recompensas aparecerán aquí.',
              );
            }

            final unlockedCount =
                achievements.where((item) => item.unlocked).length;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _AchievementsHeader(
                  unlockedCount: unlockedCount,
                  totalCount: achievements.length,
                ),
                const SizedBox(height: 22),
                ...achievements.map(
                      (achievement) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AchievementCard(
                      progress: achievement,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AchievementsHeader extends StatelessWidget {
  final int unlockedCount;
  final int totalCount;

  const _AchievementsHeader({
    required this.unlockedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount == 0 ? 0.0 : unlockedCount / totalCount;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.gold.withAlpha(120),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🏆 Colección de logros',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$unlockedCount de $totalCount desbloqueados',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          AppProgressBar(
            value: progress,
            color: AppColors.gold,
            showPercentage: true,
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final AchievementProgress progress;

  const _AchievementCard({
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final achievement = progress.achievement;
    final unlocked = progress.unlocked;

    return Opacity(
      opacity: unlocked ? 1 : 0.72,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: unlocked
                ? AppColors.gold.withAlpha(120)
                : const Color(0xFF30363D),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: unlocked
                    ? AppColors.gold.withAlpha(35)
                    : const Color(0xFF30363D),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  unlocked ? achievement.icon : '🔒',
                  style: const TextStyle(fontSize: 30),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    achievement.description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppProgressBar(
                    value: progress.progress,
                    height: 8,
                    color: unlocked ? AppColors.gold : AppColors.primary,
                    showGlow: unlocked,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+${achievement.rewardPoints}',
                  style: TextStyle(
                    color: unlocked ? AppColors.gold : AppColors.textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  progress.progressText,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}