import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/competition/competition_engine.dart';
import '../../core/competition/models/challenge_progress_event.dart';
import '../../core/game_day/game_day_service.dart';
import '../../core/progression/user_progression_service.dart';
import '../notifications/app_notification_service.dart';
import 'challenge_repository.dart';
import 'models/challenge_model.dart';
import 'models/challenge_question_model.dart';

class ChallengeService {
  const ChallengeService();

  static const AppNotificationService _notificationService =
  AppNotificationService();

  static const ChallengeRepository _challengeRepository = ChallengeRepository();
  static const CompetitionEngine _competitionEngine = CompetitionEngine();

  static const int challengePoints = 15;
  static const int maxChallengesSentPerDay = 3;

  Future<bool> canSendChallengeToday() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    final gameDay = const GameDayService().getCurrentGameDay();

    final userDocument =
    await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    final data = userDocument.data();
    if (data == null) return false;

    final sentToday = _readInt(data['challengesSentToday']);
    final lastChallengeSentGameDay = data['lastChallengeSentGameDay'];

    if (lastChallengeSentGameDay != gameDay) return true;

    return sentToday < maxChallengesSentPerDay;
  }

  Future<void> sendChallenge({
    required String toUserId,
    required String toUsername,
    required String toAvatar,
    required String fromUsername,
    required String fromAvatar,
    required ChallengeQuestionModel question,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    if (toUserId == user.uid) {
      throw Exception('No puedes desafiarte a ti mismo.');
    }

    final firestore = FirebaseFirestore.instance;
    final gameDay = const GameDayService().getCurrentGameDay();

    final senderRef = firestore.collection('users').doc(user.uid);
    final challengeRef = firestore.collection('friend_challenges').doc();

    final senderDoc = await senderRef.get();
    final senderData = senderDoc.data();

    if (senderData == null) {
      throw Exception('Usuario no encontrado.');
    }

    final lastChallengeSentGameDay = senderData['lastChallengeSentGameDay'];
    final sentToday = lastChallengeSentGameDay == gameDay
        ? _readInt(senderData['challengesSentToday'])
        : 0;

    if (sentToday >= maxChallengesSentPerDay) {
      throw Exception('Ya has enviado el máximo de retos de hoy.');
    }

    final existingPending = await firestore
        .collection('friend_challenges')
        .where('fromUserId', isEqualTo: user.uid)
        .where('toUserId', isEqualTo: toUserId)
        .where('status', isEqualTo: ChallengeStatus.pending)
        .limit(1)
        .get();

    if (existingPending.docs.isNotEmpty) {
      throw Exception('Ya tienes un reto pendiente con este jugador.');
    }

    final expiresAt = DateTime.now().add(const Duration(days: 2));
    final batch = firestore.batch();

    batch.set(challengeRef, {
      'gameDay': gameDay,
      'fromUserId': user.uid,
      'fromUsername': fromUsername,
      'fromAvatar': fromAvatar,
      'toUserId': toUserId,
      'toUsername': toUsername,
      'toAvatar': toAvatar,
      'questionId': question.id,
      'question': question.question,
      'correctAnswer': question.correctAnswer,
      'explanation': question.explanation,
      'categoryId': question.categoryId,
      'category': question.categoryName,
      'difficulty': question.difficulty,
      'receiverAnswer': null,
      'status': ChallengeStatus.pending,
      'points': challengePoints,
      'winnerUserId': null,
      'createdAt': FieldValue.serverTimestamp(),
      'answeredAt': null,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(senderRef, {
      'lastChallengeSentGameDay': gameDay,
      'challengesSentToday': FieldValue.increment(1),
      'challengesSent': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _challengeRepository.markQuestionAsUsedInBatch(
      batch: batch,
      userId: user.uid,
      questionId: question.id,
    );

    _challengeRepository.markQuestionAsUsedInBatch(
      batch: batch,
      userId: toUserId,
      questionId: question.id,
    );

    await batch.commit();

    await _notificationService.createNotification(
      userId: toUserId,
      type: 'challenge_received',
      title: 'Nuevo desafío',
      message: '$fromUsername te ha retado en ${question.categoryName}.',
      route: 'friends',
      relatedId: challengeRef.id,
      notificationId: 'challenge_received_${challengeRef.id}',
    );
  }

  Future<ChallengeAnswerResult> answerChallenge({
    required ChallengeModel challenge,
    required bool receiverAnswer,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    if (user.uid != challenge.toUserId) {
      throw Exception('Este desafío no pertenece al usuario actual.');
    }

    final firestore = FirebaseFirestore.instance;
    final challengeRef =
    firestore.collection('friend_challenges').doc(challenge.id);

    final freshChallengeDoc = await challengeRef.get();
    final freshChallengeData = freshChallengeDoc.data();

    if (freshChallengeData == null) {
      throw Exception('El desafío ya no existe.');
    }

    if (freshChallengeData['status'] != ChallengeStatus.pending) {
      throw Exception('El desafío ya ha sido respondido.');
    }

    final expiresAt = freshChallengeData['expiresAt'];

    if (expiresAt is Timestamp && expiresAt.toDate().isBefore(DateTime.now())) {
      await challengeRef.update({
        'status': ChallengeStatus.expired,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      throw Exception('El desafío ha caducado.');
    }

    final wasCorrect = receiverAnswer == challenge.correctAnswer;
    final winnerUserId = wasCorrect ? challenge.toUserId : challenge.fromUserId;
    final loserUserId = wasCorrect ? challenge.fromUserId : challenge.toUserId;

    final winnerRef = firestore.collection('users').doc(winnerUserId);
    final loserRef = firestore.collection('users').doc(loserUserId);
    final receiverRef = firestore.collection('users').doc(challenge.toUserId);

    final winnerDoc = await winnerRef.get();
    final loserDoc = await loserRef.get();

    final winnerData = winnerDoc.data();
    final loserData = loserDoc.data();

    if (winnerData == null || loserData == null) {
      throw Exception('No se pudieron actualizar los usuarios.');
    }

    final currentWinnerPoints = _readInt(winnerData['points']);
    final newWinnerPoints = currentWinnerPoints + challenge.points;

    final batch = firestore.batch();

    batch.update(challengeRef, {
      'receiverAnswer': receiverAnswer,
      'status': ChallengeStatus.answered,
      'answeredAt': FieldValue.serverTimestamp(),
      'winnerUserId': winnerUserId,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(winnerRef, {
      'points': newWinnerPoints,
      'weeklyPoints': FieldValue.increment(challenge.points),
      'monthlyPoints': FieldValue.increment(challenge.points),
      'challengesWon': FieldValue.increment(1),
      'league': UserProgressionService.calculateLeague(newWinnerPoints),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(loserRef, {
      'challengesLost': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(receiverRef, {
      'challengesReceived': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    await _competitionEngine.processChallengeResolved(
      event: ChallengeProgressEvent(
        winnerUserId: winnerUserId,
        winnerUsername: wasCorrect
            ? challenge.toUsername
            : challenge.fromUsername,
        winnerAvatar: wasCorrect ? challenge.toAvatar : challenge.fromAvatar,
        loserUserId: loserUserId,
        loserUsername: wasCorrect
            ? challenge.fromUsername
            : challenge.toUsername,
        loserAvatar: wasCorrect ? challenge.fromAvatar : challenge.toAvatar,
        categoryId: challenge.categoryId,
        categoryName: challenge.category,
        difficulty: challenge.difficulty,
        points: challenge.points,
      ),
    );

    await _notificationService.createNotification(
      userId: challenge.fromUserId,
      type: 'challenge_result',
      title: 'Tu desafío fue respondido',
      message: wasCorrect
          ? '${challenge.toUsername} acertó tu reto de ${challenge.category}.'
          : '${challenge.toUsername} falló. Has ganado ${challenge.points} puntos.',
      route: 'friends',
      relatedId: challenge.id,
      notificationId: 'challenge_result_${challenge.id}',
    );

    return ChallengeAnswerResult(
      wasCorrect: wasCorrect,
      winnerUserId: winnerUserId,
      loserUserId: loserUserId,
      points: challenge.points,
    );
  }

  Future<List<ChallengeModel>> getPendingChallenges() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('friend_challenges')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: ChallengeStatus.pending)
        .get();

    return snapshot.docs
        .map((document) => ChallengeModel.fromFirestore(document))
        .toList();
  }

  int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}

class ChallengeAnswerResult {
  final bool wasCorrect;
  final String winnerUserId;
  final String loserUserId;
  final int points;

  const ChallengeAnswerResult({
    required this.wasCorrect,
    required this.winnerUserId,
    required this.loserUserId,
    required this.points,
  });
}