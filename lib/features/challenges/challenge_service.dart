import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/game_day/game_day_service.dart';
import 'models/challenge_model.dart';
import 'models/challenge_question_model.dart';

class ChallengeService {
  const ChallengeService();

  static const int challengePoints = 15;

  Future<bool> canSendChallengeToday() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return false;
    }

    final gameDay = const GameDayService().getCurrentGameDay();

    final userDocument = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = userDocument.data();

    if (data == null) {
      return false;
    }

    return data['lastChallengeSentGameDay'] != gameDay;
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

    final gameDay = const GameDayService().getCurrentGameDay();

    final challengeReference = FirebaseFirestore.instance
        .collection('friend_challenges')
        .doc();

    final expiresAt = DateTime.now().add(
      const Duration(days: 2),
    );

    await FirebaseFirestore.instance.runTransaction(
          (transaction) async {
        final userReference = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid);

        final userDocument =
        await transaction.get(userReference);

        final userData = userDocument.data();

        if (userData == null) {
          throw Exception('Usuario no encontrado.');
        }

        final lastChallengeSentGameDay =
        userData['lastChallengeSentGameDay'];

        if (lastChallengeSentGameDay == gameDay) {
          throw Exception(
            'Ya has enviado un desafío hoy.',
          );
        }

        transaction.set(
          challengeReference,
          {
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
            'category': question.category,
            'difficulty': question.difficulty,
            'receiverAnswer': null,
            'status': ChallengeStatus.pending,
            'points': challengePoints,
            'createdAt': FieldValue.serverTimestamp(),
            'answeredAt': null,
            'expiresAt': Timestamp.fromDate(expiresAt),
          },
        );

        transaction.update(
          userReference,
          {
            'lastChallengeSentGameDay': gameDay,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      },
    );
  }

  Future<List<ChallengeModel>> getPendingChallenges() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return [];
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('friend_challenges')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: ChallengeStatus.pending)
        .get();

    return snapshot.docs
        .map((document) => ChallengeModel.fromFirestore(document))
        .toList();
  }
}