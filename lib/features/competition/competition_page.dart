import 'package:flutter/material.dart';

import '../../core/competition/rankings/competition_ranking_user.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_screen.dart';
import '../../core/widgets/app_tile.dart';
import 'competition_service.dart';
import 'widgets/competition_progress_card.dart';

class CompetitionPage extends StatelessWidget {
  const CompetitionPage({super.key});

  static const CompetitionService _competitionService = CompetitionService();

  Future<CompetitionPageData> _loadData() {
    return _competitionService.loadCompetitionPageData();
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Competición',
      child: FutureBuilder<CompetitionPageData>(
        future: _loadData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoading(
              message: 'Preparando la competición...',
            );
          }

          if (snapshot.hasError) {
            return const AppEmptyState(
              icon: '⚠️',
              title: 'No se pudo cargar',
              message: 'Inténtalo de nuevo más tarde.',
            );
          }

          final data = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _SeasonHero(data: data),
              const SizedBox(height: 18),
              CompetitionProgressCard(
                currentPosition: data.mySeasonPosition,
                totalPlayers: data.totalSeasonPlayers,
                currentPoints: data.mySeasonPoints,
                nextPositionPoints: data.nextPositionPoints,
                seasonName: data.context.season.name,
                pointsToTop10: data.pointsToTop10,
                percentileBetterThan: data.percentileBetterThan,
                leagueName: data.currentLeague.name,
                leagueEmoji: data.currentLeague.emoji,
              ),
              const SizedBox(height: 18),
              _RankingPreview(
                title: 'Ranking semanal',
                subtitle: 'Lo inmediato. Todavía puedes remontar.',
                users: data.weeklyRanking,
              ),
              const SizedBox(height: 18),
              _RankingPreview(
                title: 'Ranking temporada',
                subtitle: 'La clasificación general de la temporada.',
                users: data.seasonRanking,
              ),
              const SizedBox(height: 18),
              const _ComingSoonCard(),
            ],
          );
        },
      ),
    );
  }
}

class _SeasonHero extends StatelessWidget {
  final CompetitionPageData data;

  const _SeasonHero({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final season = data.context.season;
    final week = data.context.week;

    return AppCard(
      type: AppCardType.reward,
      showShadow: true,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🏆 Competición',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            season.name.isEmpty ? 'Temporada activa' : season.name,
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            week.id.isEmpty ? 'Semana competitiva' : 'Semana ${week.id}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Compite cada día para subir posiciones, dominar categorías y convertirte en el mejor jugador de la temporada.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _RankingPreview extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<CompetitionRankingUser> users;

  const _RankingPreview({
    required this.title,
    required this.subtitle,
    required this.users,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          if (users.isEmpty)
            const Text(
              'Todavía no hay datos disponibles.',
              style: TextStyle(
                color: AppColors.textSecondary,
              ),
            )
          else
            ...users.map(
                  (user) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RankingRow(user: user),
              ),
            ),
        ],
      ),
    );
  }
}

class _RankingRow extends StatelessWidget {
  final CompetitionRankingUser user;

  const _RankingRow({
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
          style: const TextStyle(fontSize: 24),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            user.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
    );
  }
}

class _ComingSoonCard extends StatelessWidget {
  const _ComingSoonCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      type: AppCardType.highlighted,
      padding: EdgeInsets.all(18),
      child: Column(
        children: [
          AppTile(
            icon: '⚔️',
            title: 'Retos por categoría',
            subtitle: 'Próximamente en esta versión',
          ),
          SizedBox(height: 12),
          AppTile(
            icon: '📊',
            title: 'Perfil competitivo',
            subtitle: 'Estadísticas, categorías fuertes y rivalidades',
          ),
        ],
      ),
    );
  }
}