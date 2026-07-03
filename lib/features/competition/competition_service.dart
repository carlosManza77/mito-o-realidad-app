import 'package:firebase_auth/firebase_auth.dart';

import '../../core/competition/competition_context_service.dart';
import '../../core/competition/leagues/league.dart';
import '../../core/competition/leagues/league_service.dart';
import '../../core/competition/models/competition_context.dart';
import '../../core/competition/rankings/competition_ranking_service.dart';
import '../../core/competition/rankings/competition_ranking_user.dart';

class CompetitionService {
  const CompetitionService();

  static const CompetitionContextService _contextService =
  CompetitionContextService();

  static const CompetitionRankingService _rankingService =
  CompetitionRankingService();

  static const LeagueService _leagueService = LeagueService();

  Future<CompetitionPageData> loadCompetitionPageData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final context = await _contextService.load();

    final weeklyRanking = await _rankingService.loadCurrentWeeklyRanking(
      limit: 50,
    );

    final seasonRanking = await _rankingService.loadCurrentSeasonRanking(
      limit: 50,
    );

    final mySeasonPosition = _findPosition(
      ranking: seasonRanking,
      userId: user.uid,
    );

    final mySeasonPoints = _findPoints(
      ranking: seasonRanking,
      userId: user.uid,
    );

    final nextPositionPoints = _findNextPositionPoints(
      ranking: seasonRanking,
      userId: user.uid,
      currentPoints: mySeasonPoints,
    );

    final pointsToTop10 = _pointsToTop10(
      ranking: seasonRanking,
      currentPoints: mySeasonPoints,
    );

    final percentileBetterThan = _percentileBetterThan(
      position: mySeasonPosition,
      totalPlayers: seasonRanking.length,
    );

    final currentLeague = _leagueService.leagueForPercentile(
      percentileBetterThan,
    );

    return CompetitionPageData(
      context: context,
      weeklyRanking: weeklyRanking.take(5).toList(),
      seasonRanking: seasonRanking.take(5).toList(),
      mySeasonPosition: mySeasonPosition,
      totalSeasonPlayers: seasonRanking.length,
      mySeasonPoints: mySeasonPoints,
      nextPositionPoints: nextPositionPoints,
      pointsToTop10: pointsToTop10,
      percentileBetterThan: percentileBetterThan,
      currentLeague: currentLeague,
    );
  }

  int _findPosition({
    required List<CompetitionRankingUser> ranking,
    required String userId,
  }) {
    final index = ranking.indexWhere((user) => user.userId == userId);

    if (index == -1) {
      return ranking.length + 1;
    }

    return index + 1;
  }

  int _findPoints({
    required List<CompetitionRankingUser> ranking,
    required String userId,
  }) {
    final index = ranking.indexWhere((user) => user.userId == userId);

    if (index == -1) {
      return 0;
    }

    return ranking[index].points;
  }

  int _findNextPositionPoints({
    required List<CompetitionRankingUser> ranking,
    required String userId,
    required int currentPoints,
  }) {
    final position = _findPosition(
      ranking: ranking,
      userId: userId,
    );

    if (position <= 1 || ranking.isEmpty) {
      return currentPoints;
    }

    final nextUser = ranking[position - 2];

    return nextUser.points + 1;
  }

  int _pointsToTop10({
    required List<CompetitionRankingUser> ranking,
    required int currentPoints,
  }) {
    if (ranking.length < 10) {
      return 0;
    }

    final top10User = ranking[9];
    final difference = top10User.points - currentPoints + 1;

    if (difference <= 0) {
      return 0;
    }

    return difference;
  }

  int _percentileBetterThan({
    required int position,
    required int totalPlayers,
  }) {
    if (totalPlayers <= 1) {
      return 0;
    }

    final playersBehind = totalPlayers - position;
    final percentile = (playersBehind / totalPlayers) * 100;

    return percentile.clamp(0, 100).round();
  }
}

class CompetitionPageData {
  final CompetitionContext context;
  final List<CompetitionRankingUser> weeklyRanking;
  final List<CompetitionRankingUser> seasonRanking;
  final int mySeasonPosition;
  final int totalSeasonPlayers;
  final int mySeasonPoints;
  final int nextPositionPoints;
  final int pointsToTop10;
  final int percentileBetterThan;
  final League currentLeague;

  const CompetitionPageData({
    required this.context,
    required this.weeklyRanking,
    required this.seasonRanking,
    required this.mySeasonPosition,
    required this.totalSeasonPlayers,
    required this.mySeasonPoints,
    required this.nextPositionPoints,
    required this.pointsToTop10,
    required this.percentileBetterThan,
    required this.currentLeague,
  });
}