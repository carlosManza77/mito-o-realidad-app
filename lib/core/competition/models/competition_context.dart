import 'season_model.dart';
import 'weekly_competition_model.dart';

class CompetitionContext {
  final SeasonModel season;
  final WeeklyCompetitionModel week;

  const CompetitionContext({
    required this.season,
    required this.week,
  });

  factory CompetitionContext.empty() {
    return CompetitionContext(
      season: SeasonModel.empty(),
      week: WeeklyCompetitionModel.empty(),
    );
  }

  bool get hasActiveSeason => season.isActive;

  bool get hasActiveWeek => week.isActive;

  String get seasonId => season.id;

  String get weekId => week.id;
}