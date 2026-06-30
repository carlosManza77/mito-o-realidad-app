import 'models/competition_context.dart';
import 'season_service.dart';
import 'weekly_competition_service.dart';

class CompetitionContextService {
  const CompetitionContextService();

  static const SeasonService _seasonService = SeasonService();
  static const WeeklyCompetitionService _weeklyCompetitionService =
  WeeklyCompetitionService();

  Future<CompetitionContext> load() async {
    final season = await _seasonService.loadCurrentSeason();
    final week = await _weeklyCompetitionService.loadCurrentWeek();

    return CompetitionContext(
      season: season,
      week: week,
    );
  }
}