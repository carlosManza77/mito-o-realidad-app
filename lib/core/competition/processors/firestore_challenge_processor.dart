import 'package:cloud_firestore/cloud_firestore.dart';

import '../competition_context_service.dart';
import '../competition_repository.dart';
import '../models/challenge_progress_event.dart';
import 'challenge_processor.dart';

class FirestoreChallengeProcessor implements ChallengeProcessor {
  const FirestoreChallengeProcessor();

  static const CompetitionContextService _contextService =
  CompetitionContextService();

  static const CompetitionRepository _repository = CompetitionRepository();

  @override
  Future<void> process({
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

    final pairId = _pairId(
      userAId: event.winnerUserId,
      userBId: event.loserUserId,
    );

    final headToHeadRef = _repository.headToHeadRef(
      pairId: pairId,
    );

    batch.set(
      headToHeadRef,
      {
        'pairId': pairId,
        'users': [
          event.winnerUserId,
          event.loserUserId,
        ],
        'userProfiles': {
          event.winnerUserId: {
            'username': event.winnerUsername,
            'avatar': event.winnerAvatar,
          },
          event.loserUserId: {
            'username': event.loserUsername,
            'avatar': event.loserAvatar,
          },
        },
        'lastWinnerUserId': event.winnerUserId,
        'lastChallengeAt': FieldValue.serverTimestamp(),
        'totalChallenges': FieldValue.increment(1),
        'winsByUser': {
          event.winnerUserId: FieldValue.increment(1),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  String _pairId({
    required String userAId,
    required String userBId,
  }) {
    final ids = [userAId, userBId]..sort();
    return '${ids[0]}_${ids[1]}';
  }
}