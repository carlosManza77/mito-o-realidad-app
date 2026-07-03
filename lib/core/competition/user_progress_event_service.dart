import 'package:cloud_firestore/cloud_firestore.dart';

import 'competition_context_service.dart';
import 'competition_repository.dart';
import 'models/competition_context.dart';
import 'models/daily_question_progress_event.dart';
import 'models/daily_results_progress_event.dart';
import 'scoring_service.dart';
import 'models/challenge_progress_event.dart';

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
    await registerDailyResultsProcessed(
      event: DailyResultsProgressEvent(
        userId: event.userId,
        username: event.username,
        avatar: event.avatar,
        gameDay: '',
        questionEvents: [event],
        correctAnswers: event.isCorrect ? 1 : 0,
        totalQuestions: 1,
        currentStreak: 0,
      ),
    );
  }

  Future<void> registerDailyResultsProcessed({
    required DailyResultsProgressEvent event,
  }) async {
    final context = await _contextService.load();
    final batch = _repository.batch();

    final categories = <String, _CategoryProgress>{};
    var totalQuestionPoints = 0;

    for (final questionEvent in event.questionEvents) {
      final scoring = _scoringService.calculateDailyQuestionPoints(
        isCorrect: questionEvent.isCorrect,
        difficulty: questionEvent.difficulty,
        communityAccuracy: questionEvent.communityAccuracy,
      );

      totalQuestionPoints += scoring.totalPoints;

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
        'dailyQuestionPoints': FieldValue.increment(totalQuestionPoints),
        'dailyCompletionBonusPoints':
        FieldValue.increment(completionScoring.totalPoints),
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
          'username': event.username,
          'avatar': event.avatar,
          'points': FieldValue.increment(totalQuestionPoints),
          'questionsAnswered': FieldValue.increment(event.totalQuestions),
          'questionsCorrect': FieldValue.increment(event.correctAnswers),
          'dailyGamesPlayed': FieldValue.increment(1),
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
          'username': event.username,
          'avatar': event.avatar,
          'seasonPoints': FieldValue.increment(totalQuestionPoints),
          'questionsAnswered': FieldValue.increment(event.totalQuestions),
          'questionsCorrect': FieldValue.increment(event.correctAnswers),
          'dailyGamesPlayed': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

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

      if (context.hasActiveSeason) {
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

    await batch.commit();
  }
  Future<void> registerChallengeResolved({
    required ChallengeProgressEvent event,
  }) async {
    final context = await _contextService.load();
    final batch = _repository.batch();

    final winnerStatsRef = _repository.userStatsRef(event.winnerUserId);
    final loserStatsRef = _repository.userStatsRef(event.loserUserId);

    batch.set(
      winnerStatsRef,
      {
        'challengesWon': FieldValue.increment(1),
        'challengePoints': FieldValue.increment(event.points),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    batch.set(
      loserStatsRef,
      {
        'challengesLost': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final winnerCategoryStatsRef = _repository.userCategoryStatsRef(
      userId: event.winnerUserId,
      categoryId: event.categoryId,
    );

    final loserCategoryStatsRef = _repository.userCategoryStatsRef(
      userId: event.loserUserId,
      categoryId: event.categoryId,
    );

    batch.set(
      winnerCategoryStatsRef,
      {
        'categoryId': event.categoryId,
        'categoryName': event.categoryName,
        'challengesWon': FieldValue.increment(1),
        'points': FieldValue.increment(event.points),
        'weeklyPoints': FieldValue.increment(event.points),
        'seasonPoints': FieldValue.increment(event.points),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    batch.set(
      loserCategoryStatsRef,
      {
        'categoryId': event.categoryId,
        'categoryName': event.categoryName,
        'challengesLost': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (context.hasActiveWeek) {
      final weeklyRankingRef = _repository.weeklyRankingRef(
        weekId: context.weekId,
        userId: event.winnerUserId,
      );

      batch.set(
        weeklyRankingRef,
        {
          'userId': event.winnerUserId,
          'username': event.winnerUsername,
          'avatar': event.winnerAvatar,
          'points': FieldValue.increment(event.points),
          'challengesWon': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    if (context.hasActiveSeason) {
      final seasonParticipantRef = _repository.seasonParticipantRef(
        seasonId: context.seasonId,
        userId: event.winnerUserId,
      );

      batch.set(
        seasonParticipantRef,
        {
          'userId': event.winnerUserId,
          'username': event.winnerUsername,
          'avatar': event.winnerAvatar,
          'seasonPoints': FieldValue.increment(event.points),
          'challengesWon': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      final categoryRankingRef = _repository.categoryRankingRef(
        periodId: context.seasonId,
        categoryId: event.categoryId,
        userId: event.winnerUserId,
      );

      batch.set(
        categoryRankingRef,
        {
          'userId': event.winnerUserId,
          'username': event.winnerUsername,
          'avatar': event.winnerAvatar,
          'categoryId': event.categoryId,
          'categoryName': event.categoryName,
          'points': FieldValue.increment(event.points),
          'challengesWon': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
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