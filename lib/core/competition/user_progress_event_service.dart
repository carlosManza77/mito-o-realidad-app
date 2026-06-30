import 'package:cloud_firestore/cloud_firestore.dart';

import 'competition_context_service.dart';
import 'competition_repository.dart';
import 'models/competition_context.dart';
import 'models/daily_question_progress_event.dart';
import 'scoring_service.dart';

class UserProgressEventService {
  const UserProgressEventService();

  static const CompetitionContextService _contextService =
  CompetitionContextService();

  static const ScoringService _scoringService = ScoringService();
  static const CompetitionRepository _repository = CompetitionRepository();

  Future<CompetitionContext> loadCompetitionContext() {
    return _contextService.load();
  }

  Future<void> registerDailyQuestionAnswered({
    required DailyQuestionProgressEvent event,
  }) async {
    final context = await _contextService.load();

    final scoring = _scoringService.calculateDailyQuestionPoints(
      isCorrect: event.isCorrect,
      difficulty: event.difficulty,
      communityAccuracy: event.communityAccuracy,
    );

    final batch = _repository.batch();

    final userStatsRef = _repository.userStatsRef(event.userId);
    final categoryStatsRef = _repository.userCategoryStatsRef(
      userId: event.userId,
      categoryId: event.categoryId,
    );

    batch.set(
      userStatsRef,
      {
        'questionsAnswered': FieldValue.increment(1),
        'questionsCorrect': FieldValue.increment(event.isCorrect ? 1 : 0),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    batch.set(
      categoryStatsRef,
      {
        'categoryId': event.categoryId,
        'categoryName': event.categoryName,
        'answered': FieldValue.increment(1),
        'correct': FieldValue.increment(event.isCorrect ? 1 : 0),
        'points': FieldValue.increment(scoring.totalPoints),
        'weeklyPoints': FieldValue.increment(scoring.totalPoints),
        'seasonPoints': FieldValue.increment(scoring.totalPoints),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (context.hasActiveWeek) {
      final weeklyRankingRef = _repository.weeklyRankingRef(
        weekId: context.weekId,
        userId: event.userId,
      );

      batch.set(
        weeklyRankingRef,
        {
          'userId': event.userId,
          'points': FieldValue.increment(scoring.totalPoints),
          'questionsAnswered': FieldValue.increment(1),
          'questionsCorrect': FieldValue.increment(event.isCorrect ? 1 : 0),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    if (context.hasActiveSeason) {
      final seasonParticipantRef = _repository.seasonParticipantRef(
        seasonId: context.seasonId,
        userId: event.userId,
      );

      batch.set(
        seasonParticipantRef,
        {
          'userId': event.userId,
          'seasonPoints': FieldValue.increment(scoring.totalPoints),
          'questionsAnswered': FieldValue.increment(1),
          'questionsCorrect': FieldValue.increment(event.isCorrect ? 1 : 0),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      final categoryRankingRef = _repository.categoryRankingRef(
        periodId: context.seasonId,
        categoryId: event.categoryId,
        userId: event.userId,
      );

      batch.set(
        categoryRankingRef,
        {
          'userId': event.userId,
          'categoryId': event.categoryId,
          'categoryName': event.categoryName,
          'points': FieldValue.increment(scoring.totalPoints),
          'answered': FieldValue.increment(1),
          'correct': FieldValue.increment(event.isCorrect ? 1 : 0),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }
}