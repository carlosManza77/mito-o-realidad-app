import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/app_screen.dart';
import 'competition_ranking_service.dart';
import 'competition_ranking_user.dart';

class DebugCompetitionRankingPage extends StatelessWidget {
  const DebugCompetitionRankingPage({super.key});

  static const CompetitionRankingService _rankingService =
  CompetitionRankingService();

  Future<_DebugRankingData> _loadData() async {
    final weekly = await _rankingService.loadCurrentWeeklyRanking();
    final season = await _rankingService.loadCurrentSeasonRanking();

    return _DebugRankingData(
      weekly: weekly,
      season: season,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Debug Rankings V3',
      child: FutureBuilder<_DebugRankingData>(
        future: _loadData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoading(
              message: 'Cargando rankings V3...',
            );
          }

          if (snapshot.hasError) {
            return const AppEmptyState(
              icon: '⚠️',
              title: 'Error en rankings V3',
              message: 'No se pudieron cargar los rankings internos.',
            );
          }

          final data = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _RankingSection(
                title: 'Ranking semanal',
                users: data.weekly,
              ),
              const SizedBox(height: 24),
              _RankingSection(
                title: 'Ranking temporada',
                users: data.season,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RankingSection extends StatelessWidget {
  final String title;
  final List<CompetitionRankingUser> users;

  const _RankingSection({
    required this.title,
    required this.users,
  });

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return Text(
        '$title: sin datos todavía',
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 15,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        ...users.map(
              (user) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RankingUserTile(user: user),
          ),
        ),
      ],
    );
  }
}

class _RankingUserTile extends StatelessWidget {
  final CompetitionRankingUser user;

  const _RankingUserTile({
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              '#${user.position}',
              style: const TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            user.avatar,
            style: const TextStyle(fontSize: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              user.username,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            '${user.points} pts',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DebugRankingData {
  final List<CompetitionRankingUser> weekly;
  final List<CompetitionRankingUser> season;

  const _DebugRankingData({
    required this.weekly,
    required this.season,
  });
}