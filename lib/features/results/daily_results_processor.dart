import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/game_day/game_day_service.dart';
import '../../core/progression/user_progression_service.dart';
import '../../core/competition/user_progress_event_service.dart';
import '../achievements/achievement_service.dart';
import 'models/results_data.dart';
import '../../core/competition/models/daily_question_progress_event.dart';

class DailyResultsProcessor {
  const DailyResultsProcessor();

  static const int pointsPerCorrectAnswer = 10;

  static const GameDayService _gameDayService = GameDayService();
  static const UserProgressionService _progressionService =
  UserProgressionService();
  static const AchievementService _achievementService = AchievementService();
  static const UserProgressEventService _progressEventService =
  UserProgressEventService();

  Future<ResultsData> processYesterdayResults() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final yesterday = _gameDayService.getYesterdayGameDay();

    final userAnswerRef = FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .collection('daily_answers')
        .doc(yesterday);

    final userAnswerDoc = await userAnswerRef.get();

    if (!userAnswerDoc.exists) {
      return ResultsData.empty(date: yesterday);
    }

    final questionsDoc = await FirebaseFirestore.instance
        .collection('daily_questions')
        .doc(yesterday)
        .get();

    if (!questionsDoc.exists) {
      return ResultsData.empty(date: yesterday);
    }

    final userAnswerData = userAnswerDoc.data();
    final questionsData = questionsDoc.data();

    if (userAnswerData == null || questionsData == null) {
      return ResultsData.empty(date: yesterday);
    }

    final results = _buildResults(
      userAnswerData: userAnswerData,
      questionsData: questionsData,
    );

    final totalPoints = results.fold<int>(
      0,
          (total, result) => total + result.points,
    );

    final correctAnswers = results.where((result) => result.isCorrect).length;
    final incorrectAnswers = results.length - correctAnswers;

    final wasAlreadyProcessed = userAnswerData['pointsProcessed'] == true;

    await _progressionService.processDailyResults(
      userId: firebaseUser.uid,
      userAnswerRef: userAnswerRef,
      earnedPoints: totalPoints,
      correctAnswers: correctAnswers,
      incorrectAnswers: incorrectAnswers,
    );

    if (!wasAlreadyProcessed) {
      for (final result in results) {
        await _progressEventService.registerDailyQuestionAnswered(
          event: DailyQuestionProgressEvent(
            userId: firebaseUser.uid,
            categoryId: result.categoryId,
            categoryName: result.categoryName,
            difficulty: result.difficulty,
            isCorrect: result.isCorrect,
          ),
        );
      }
    }

    final unlockedAchievements =
    await _achievementService.checkAndUnlockAchievements(
      userId: firebaseUser.uid,
    );

    return ResultsData(
      date: yesterday,
      results: results,
      totalPoints: totalPoints,
      unlockedAchievementsCount: unlockedAchievements.length,
    );
  }

  List<ResultItem> _buildResults({
    required Map<String, dynamic> userAnswerData,
    required Map<String, dynamic> questionsData,
  }) {
    final rawAnswers = userAnswerData['answers'] as List<dynamic>? ?? [];
    final rawQuestions = questionsData['questions'] as List<dynamic>? ?? [];

    final questionsById = <String, Map<String, dynamic>>{};

    for (final rawQuestion in rawQuestions) {
      final question = Map<String, dynamic>.from(rawQuestion as Map);
      final questionId = question['id'] as String? ?? '';

      if (questionId.isEmpty) continue;

      questionsById[questionId] = question;
    }

    final results = <ResultItem>[];

    for (final rawAnswer in rawAnswers) {
      final answerMap = Map<String, dynamic>.from(rawAnswer as Map);
      final questionId = answerMap['questionId'] as String? ?? '';
      final question = questionsById[questionId];

      if (question == null) continue;

      final userAnswer = answerMap['answer'] == true;
      final correctAnswer = question['correctAnswer'] == true;
      final isCorrect = userAnswer == correctAnswer;

      final categoryName = _readString(
        question['category'],
        fallback: 'General',
      );

      results.add(
        ResultItem(
          questionId: questionId,
          question: _readString(question['question']),
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
          explanation: _readString(question['explanation']),
          points: isCorrect ? pointsPerCorrectAnswer : 0,
          categoryId: _normalizeCategoryId(categoryName),
          categoryName: categoryName,
          difficulty: _readString(
            question['difficulty'],
            fallback: 'medium',
          ),
        ),
      );
    }

    return results;
  }

  String _readString(
      dynamic value, {
        String fallback = '',
      }) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return fallback;
  }

  String _normalizeCategoryId(String categoryName) {
    final normalized = categoryName
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    if (normalized.isEmpty) {
      return 'general';
    }

    return normalized;
  }
}