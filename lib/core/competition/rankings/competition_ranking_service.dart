import 'package:cloud_firestore/cloud_firestore.dart';

import '../competition_context_service.dart';
import 'competition_ranking_user.dart';

class CompetitionRankingService {
  const CompetitionRankingService();

  static const CompetitionContextService _contextService =
  CompetitionContextService();

  Future<List<CompetitionRankingUser>> loadCurrentWeeklyRanking({
    int limit = 50,
  }) async {
    final context = await _contextService.load();

    if (!context.hasActiveWeek) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('weekly_rankings')
        .doc(context.weekId)
        .collection('users')
        .orderBy('points', descending: true)
        .limit(limit)
        .get();

    return _mapRanking(snapshot.docs, pointsField: 'points');
  }

  Future<List<CompetitionRankingUser>> loadCurrentSeasonRanking({
    int limit = 50,
  }) async {
    final context = await _contextService.load();

    if (!context.hasActiveSeason) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('season_participants')
        .doc(context.seasonId)
        .collection('users')
        .orderBy('seasonPoints', descending: true)
        .limit(limit)
        .get();

    return _mapRanking(snapshot.docs, pointsField: 'seasonPoints');
  }

  Future<List<CompetitionRankingUser>> loadCurrentCategoryRanking({
    required String categoryId,
    int limit = 50,
  }) async {
    final context = await _contextService.load();

    if (!context.hasActiveSeason) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('category_rankings')
        .doc(context.seasonId)
        .collection('categories')
        .doc(categoryId)
        .collection('users')
        .orderBy('points', descending: true)
        .limit(limit)
        .get();

    return _mapRanking(snapshot.docs, pointsField: 'points');
  }

  List<CompetitionRankingUser> _mapRanking(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
        required String pointsField,
      }) {
    return docs.asMap().entries.map((entry) {
      return CompetitionRankingUser.fromMap(
        id: entry.value.id,
        data: entry.value.data(),
        position: entry.key + 1,
        pointsField: pointsField,
      );
    }).toList();
  }
}