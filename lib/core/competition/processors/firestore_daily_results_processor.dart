import 'package:cloud_firestore/cloud_firestore.dart';

import '../competition_context_service.dart';
import '../competition_repository.dart';
import '../models/competition_context.dart';
import '../models/daily_results_progress_event.dart';
import '../scoring_service.dart';
import 'daily_results_processor_v3.dart';

class FirestoreDailyResultsProcessor implements DailyResultsProcessorV3 {
  const FirestoreDailyResultsProcessor();

  static const CompetitionContextService _contextService =
  CompetitionContextService();

  static const CompetitionRepository _repository = CompetitionRepository();
  static const ScoringService _scoringService = ScoringService();

  @override
  Future<void> process({
    required DailyResultsProgressEvent event,
  }) async {
    final context = await _contextService.load();
    final batch = _repository.batch();

    _writeUserStats(
      batch: batch,
      event: event,
    );

    _writeWeeklyRanking(
      batch: batch,
      context: context,
      event: event,
    );

    _writeSeasonParticipant(
      batch: batch,
      context: context,
      event: event,
    );

    _writeCategoryStatsAndRankings(
      batch: batch,
      context: context,
      event: event,
    );

    await batch.commit();
  }

  void _writeUserStats({
    required WriteBatch batch,
    required DailyResultsProgressEvent event,
  }) {
    final questionPoints = _calculateQuestionPoints(event);
    final completionScoring = _scoringService.calculateDailyCompletionBonus(
      correctAnswers: event.correctAnswers,
      totalQuestions: event.totalQuestions,
      currentStreak: event.currentStreak,
    );

    final userStatsRef = _repository.userStatsRef(event.userId);

    batch.set(
      userStatsRef,
      {
        'questionsAnswered': FieldValue.increment(event.totalQuestions),
        'questionsCorrect': FieldValue.increment(event.correctAnswers),
        'dailyGamesPlayed': FieldValue.increment(1),
        'perfectDays': FieldValue.increment(event.isPerfectDay ? 1 : 0),
        'dailyQuestionPoints': FieldValue.increment(questionPoints),
        'dailyCompletionBonusPoints':
        FieldValue.increment(completionScoring.totalPoints),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  void _writeWeeklyRanking({
    required WriteBatch batch,
    required CompetitionContext context,
    required DailyResultsProgressEvent event,
  }) {
    if (!context.hasActiveWeek) return;

    final questionPoints = _calculateQuestionPoints(event);

    final weeklyRankingRef = _repository.weeklyRankingRef(
      weekId: context.weekId,
      userId: event.userId,
    );

    batch.set(
      weeklyRankingRef,
      {
        'userId': event.userId,
        'username': event.username,
        'avatar': event.avatar,
        'points': FieldValue.increment(questionPoints),
        'questionsAnswered': FieldValue.increment(event.totalQuestions),
        'questionsCorrect': FieldValue.increment(event.correctAnswers),
        'dailyGamesPlayed': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  void _writeSeasonParticipant({
    required WriteBatch batch,
    required CompetitionContext context,
    required DailyResultsProgressEvent event,
  }) {
    if (!context.hasActiveSeason) return;

    final questionPoints = _calculateQuestionPoints(event);

    final seasonParticipantRef = _repository.seasonParticipantRef(
      seasonId: context.seasonId,
      userId: event.userId,
    );

    batch.set(
      seasonParticipantRef,
      {
        'userId': event.userId,
        'username': event.username,
        'avatar': event.avatar,
        'seasonPoints': FieldValue.increment(questionPoints),
        'questionsAnswered': FieldValue.increment(event.totalQuestions),
        'questionsCorrect': FieldValue.increment(event.correctAnswers),
        'dailyGamesPlayed': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  void _writeCategoryStatsAndRankings({
    required WriteBatch batch,
    required CompetitionContext context,
    required DailyResultsProgressEvent event,
  }) {
    final categories = _buildCategoryProgress(event);

    for (final category in categories.values) {
      final categoryStatsRef = _repository.userCategoryStatsRef(
        userId: event.userId,
        categoryId: category.categoryId,
      );

      batch.set(
        categoryStatsRef,
        {
          'categoryId': category.categoryId,
          'categoryName': category.categoryName,
          'answered': FieldValue.increment(category.answered),
          'correct': FieldValue.increment(category.correct),
          'points': FieldValue.increment(category.points),
          'weeklyPoints': FieldValue.increment(category.points),
          'seasonPoints': FieldValue.increment(category.points),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (!context.hasActiveSeason) continue;

      final categoryRankingRef = _repository.categoryRankingRef(
        periodId: context.seasonId,
        categoryId: category.categoryId,
        userId: event.userId,
      );

      batch.set(
        categoryRankingRef,
        {
          'userId': event.userId,
          'username': event.username,
          'avatar': event.avatar,
          'categoryId': category.categoryId,
          'categoryName': category.categoryName,
          'points': FieldValue.increment(category.points),
          'answered': FieldValue.increment(category.answered),
          'correct': FieldValue.increment(category.correct),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
  }

  int _calculateQuestionPoints(DailyResultsProgressEvent event) {
    return event.questionEvents.fold<int>(
      0,
          (total, questionEvent) {
        final scoring = _scoringService.calculateDailyQuestionPoints(
          isCorrect: questionEvent.isCorrect,
          difficulty: questionEvent.difficulty,
          communityAccuracy: questionEvent.communityAccuracy,
        );

        return total + scoring.totalPoints;
      },
    );
  }

  Map<String, _CategoryProgress> _buildCategoryProgress(
      DailyResultsProgressEvent event,
      ) {
    final categories = <String, _CategoryProgress>{};

    for (final questionEvent in event.questionEvents) {
      final scoring = _scoringService.calculateDailyQuestionPoints(
        isCorrect: questionEvent.isCorrect,
        difficulty: questionEvent.difficulty,
        communityAccuracy: questionEvent.communityAccuracy,
      );

      final currentCategory = categories[questionEvent.categoryId];

      if (currentCategory == null) {
        categories[questionEvent.categoryId] = _CategoryProgress(
          categoryId: questionEvent.categoryId,
          categoryName: questionEvent.categoryName,
          answered: 1,
          correct: questionEvent.isCorrect ? 1 : 0,
          points: scoring.totalPoints,
        );
      } else {
        categories[questionEvent.categoryId] = currentCategory.copyWithAdded(
          answered: 1,
          correct: questionEvent.isCorrect ? 1 : 0,
          points: scoring.totalPoints,
        );
      }
    }

    return categories;
  }
}

class _CategoryProgress {
  final String categoryId;
  final String categoryName;
  final int answered;
  final int correct;
  final int points;

  const _CategoryProgress({
    required this.categoryId,
    required this.categoryName,
    required this.answered,
    required this.correct,
    required this.points,
  });

  _CategoryProgress copyWithAdded({
    required int answered,
    required int correct,
    required int points,
  }) {
    return _CategoryProgress(
      categoryId: categoryId,
      categoryName: categoryName,
      answered: this.answered + answered,
      correct: this.correct + correct,
      points: this.points + points,
    );
  }
}