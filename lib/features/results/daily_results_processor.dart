import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/game_day/game_day_service.dart';
import '../../core/progression/user_progression_service.dart';
import '../achievements/achievement_service.dart';
import 'models/results_data.dart';
import '../../core/competition/models/daily_question_progress_event.dart';
import '../../core/competition/models/daily_results_progress_event.dart';
import '../../core/competition/categories/competition_category.dart';
import '../../core/competition/competition_engine.dart';

class DailyResultsProcessor {
  const DailyResultsProcessor();

  static const int pointsPerCorrectAnswer = 10;

  static const GameDayService _gameDayService = GameDayService();
  static const UserProgressionService _progressionService =
  UserProgressionService();
  static const AchievementService _achievementService = AchievementService();
  static const CompetitionEngine _competitionEngine = CompetitionEngine();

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

    final v3StatsAlreadyProcessed = userAnswerData['v3StatsProcessed'] == true;

    await _progressionService.processDailyResults(
      userId: firebaseUser.uid,
      userAnswerRef: userAnswerRef,
      earnedPoints: totalPoints,
      correctAnswers: correctAnswers,
      incorrectAnswers: incorrectAnswers,
    );

    if (!v3StatsAlreadyProcessed) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      final userData = userDoc.data() ?? {};

      final currentStreak = _readInt(userData['streak']);

      final username = _readString(
        userData['username'],
        fallback: 'Usuario',
      );

      final avatar = _readString(
        userData['avatar'],
        fallback: 'owl',
      );

      final questionEvents = results
          .map(
            (result) => DailyQuestionProgressEvent(
              userId: firebaseUser.uid,
              username: username,
              avatar: avatar,
              categoryId: result.categoryId,
              categoryName: result.categoryName,
              difficulty: result.difficulty,
              isCorrect: result.isCorrect,
            ),
      )
          .toList();

      await _competitionEngine.processDailyResults(
        event: DailyResultsProgressEvent(
          userId: firebaseUser.uid,
          username: username,
          avatar: avatar,
          gameDay: yesterday,
          questionEvents: questionEvents,
          correctAnswers: correctAnswers,
          totalQuestions: results.length,
          currentStreak: currentStreak,
        ),
      );
      await userAnswerRef.set(
        {
          'v3StatsProcessed': true,
          'v3StatsProcessedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      debugPrint('V3 stats processed for $yesterday');
    }
    else {
      debugPrint('V3 stats already processed for $yesterday');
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

      final rawCategoryName = _readString(
        question['category'],
        fallback: 'General',
      );

      final category = CompetitionCategory.fromName(rawCategoryName);

      results.add(
        ResultItem(
          questionId: questionId,
          question: _readString(question['question']),
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
          explanation: _readString(question['explanation']),
          points: isCorrect ? pointsPerCorrectAnswer : 0,
          categoryId: category.id,
          categoryName: category.name,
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

  int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}