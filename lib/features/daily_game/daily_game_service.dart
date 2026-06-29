import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/game_day/game_day_service.dart';
import 'models/daily_game_result_model.dart';
import 'models/question_model.dart';
import 'models/user_answer_model.dart';

class DailyGameService {
  const DailyGameService();

  static const GameDayService _gameDayService = GameDayService();

  Future<DailyGameLoadResult> loadTodayGame() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final currentGameDay = _gameDayService.getCurrentGameDay();

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid);

    final answerDocument =
    await userRef.collection('daily_answers').doc(currentGameDay).get();

    if (answerDocument.exists) {
      return const DailyGameLoadResult(
        alreadyPlayed: true,
        questions: [],
      );
    }

    final questionsDocument = await FirebaseFirestore.instance
        .collection('daily_questions')
        .doc(currentGameDay)
        .get();

    if (!questionsDocument.exists) {
      throw Exception('No hay preguntas para hoy.');
    }

    final data = questionsDocument.data();

    if (data == null || data['questions'] == null) {
      throw Exception('El documento de preguntas está vacío.');
    }

    final rawQuestions = data['questions'] as List<dynamic>;

    final questions = rawQuestions
        .map(
          (item) => QuestionModel.fromMap(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();

    return DailyGameLoadResult(
      alreadyPlayed: false,
      questions: questions,
    );
  }

  Future<DailyGameSubmitResult> submitTodayGame({
    required List<UserAnswerModel> answers,
  }) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final currentGameDay = _gameDayService.getCurrentGameDay();

    final result = DailyGameResultModel(
      userId: firebaseUser.uid,
      date: currentGameDay,
      completed: true,
      pointsProcessed: false,
      answers: answers,
      completedAt: DateTime.now(),
    );

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid);

    final answerRef = userRef.collection('daily_answers').doc(currentGameDay);

    var streakToShow = 1;
    var alreadyPlayed = false;

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final existingAnswerSnapshot = await transaction.get(answerRef);

      if (existingAnswerSnapshot.exists) {
        alreadyPlayed = true;
        return;
      }

      final userSnapshot = await transaction.get(userRef);
      final userData = userSnapshot.data();

      if (userData == null) {
        throw Exception('Usuario no encontrado.');
      }

      final currentStreak = _readInt(userData['streak']);
      final currentBestStreak = _readInt(userData['bestStreak']);
      final lastPlayedGameDay = userData['lastPlayedGameDay'];

      var newStreak = 1;

      if (lastPlayedGameDay is String && lastPlayedGameDay.isNotEmpty) {
        if (_gameDayService.isConsecutiveGameDay(
          previousGameDay: lastPlayedGameDay,
          currentGameDay: currentGameDay,
        )) {
          newStreak = currentStreak + 1;
        } else if (lastPlayedGameDay == currentGameDay) {
          newStreak = currentStreak;
        }
      }

      final newBestStreak =
      newStreak > currentBestStreak ? newStreak : currentBestStreak;

      streakToShow = newStreak;

      transaction.set(answerRef, result.toFirestore());

      transaction.update(userRef, {
        'streak': newStreak,
        'bestStreak': newBestStreak,
        'lastPlayedGameDay': currentGameDay,
        'gamesPlayed': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return DailyGameSubmitResult(
      streak: streakToShow,
      alreadyPlayed: alreadyPlayed,
    );
  }

  int _readInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return 0;
  }
}

class DailyGameLoadResult {
  final bool alreadyPlayed;
  final List<QuestionModel> questions;

  const DailyGameLoadResult({
    required this.alreadyPlayed,
    required this.questions,
  });
}

class DailyGameSubmitResult {
  final int streak;
  final bool alreadyPlayed;

  const DailyGameSubmitResult({
    required this.streak,
    required this.alreadyPlayed,
  });
}