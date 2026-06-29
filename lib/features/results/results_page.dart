import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/game_day/game_day_service.dart';
import '../../core/progression/user_progression_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_progress_bar.dart';
import '../../core/widgets/app_screen.dart';
import '../achievements/achievement_service.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  static const int pointsPerCorrectAnswer = 10;

  static const GameDayService _gameDayService = GameDayService();
  static const UserProgressionService _progressionService =
  UserProgressionService();
  static const AchievementService _achievementService = AchievementService();

  Future<ResultsData> _loadResults() async {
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

    await _progressionService.processDailyResults(
      userId: firebaseUser.uid,
      userAnswerRef: userAnswerRef,
      earnedPoints: totalPoints,
      correctAnswers: correctAnswers,
      incorrectAnswers: incorrectAnswers,
    );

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

      if (questionId.isEmpty) {
        continue;
      }

      questionsById[questionId] = question;
    }

    final results = <ResultItem>[];

    for (final rawAnswer in rawAnswers) {
      final answerMap = Map<String, dynamic>.from(rawAnswer as Map);
      final questionId = answerMap['questionId'] as String? ?? '';
      final question = questionsById[questionId];

      if (question == null) {
        continue;
      }

      final userAnswer = answerMap['answer'] == true;
      final correctAnswer = question['correctAnswer'] == true;
      final isCorrect = userAnswer == correctAnswer;

      results.add(
        ResultItem(
          question: question['question'] as String? ?? '',
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
          explanation: question['explanation'] as String? ?? '',
          points: isCorrect ? pointsPerCorrectAnswer : 0,
        ),
      );
    }

    return results;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ResultsData>(
      future: _loadResults(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppScreen(
            title: 'Resultados',
            child: AppLoading(
              message: 'Nova está calculando tus resultados...',
            ),
          );
        }

        if (snapshot.hasError) {
          return const AppScreen(
            title: 'Resultados',
            child: AppEmptyState(
              icon: '⚠️',
              title: 'No se pudieron cargar los resultados',
              message: 'Inténtalo de nuevo más tarde.',
            ),
          );
        }

        final data = snapshot.data!;

        if (data.results.isEmpty) {
          return AppScreen(
            title: 'Resultados',
            child: AppEmptyState(
              icon: '🕒',
              title: 'Aún no hay resultados',
              message:
              'No encontramos una partida completada para el día ${data.date}. Juega hoy y vuelve mañana para ver tus resultados.',
            ),
          );
        }

        return AppScreen(
          title: 'Resultados',
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _ResultsHeader(data: data),
              const SizedBox(height: 20),
              _SummaryCard(data: data),
              const SizedBox(height: 24),
              const Text(
                'Tus respuestas',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...data.results.map(
                    (result) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _ResultCard(result: result),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ResultsData {
  final String date;
  final List<ResultItem> results;
  final int totalPoints;
  final int unlockedAchievementsCount;

  const ResultsData({
    required this.date,
    required this.results,
    required this.totalPoints,
    required this.unlockedAchievementsCount,
  });

  int get correctAnswers => results.where((result) => result.isCorrect).length;

  int get totalQuestions => results.length;

  double get successRate {
    if (totalQuestions == 0) {
      return 0;
    }

    return correctAnswers / totalQuestions;
  }

  String get headline {
    if (successRate == 1) {
      return '¡Perfecto!';
    }

    if (successRate >= 0.66) {
      return '¡Muy bien!';
    }

    if (successRate >= 0.33) {
      return 'Buen intento';
    }

    return 'Mañana remontamos';
  }

  String get emoji {
    if (successRate == 1) {
      return '🎉';
    }

    if (successRate >= 0.66) {
      return '🔥';
    }

    if (successRate >= 0.33) {
      return '💪';
    }

    return '🧠';
  }

  factory ResultsData.empty({
    required String date,
  }) {
    return ResultsData(
      date: date,
      results: const [],
      totalPoints: 0,
      unlockedAchievementsCount: 0,
    );
  }
}

class ResultItem {
  final String question;
  final bool userAnswer;
  final bool correctAnswer;
  final String explanation;
  final int points;

  const ResultItem({
    required this.question,
    required this.userAnswer,
    required this.correctAnswer,
    required this.explanation,
    required this.points,
  });

  bool get isCorrect => userAnswer == correctAnswer;

  String get userAnswerText => userAnswer ? 'REALIDAD' : 'MITO';

  String get correctAnswerText => correctAnswer ? 'REALIDAD' : 'MITO';
}

class _ResultsHeader extends StatelessWidget {
  final ResultsData data;

  const _ResultsHeader({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${data.emoji} ${data.headline}',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 32,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Resultados reales del día ${data.date}.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final ResultsData data;

  const _SummaryCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: data.successRate >= 0.66 ? AppCardType.reward : AppCardType.highlighted,
      showShadow: true,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Text(
            data.emoji,
            style: const TextStyle(fontSize: 54),
          ),
          const SizedBox(height: 10),
          Text(
            '${data.correctAnswers}/${data.totalQuestions}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 46,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'aciertos',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 18),
          AppProgressBar(
            value: data.successRate,
            height: 14,
            color: data.successRate >= 0.66 ? AppColors.gold : AppColors.primary,
            showGlow: true,
          ),
          const SizedBox(height: 18),
          Text(
            '+${data.totalPoints} puntos',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (data.unlockedAchievementsCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              data.unlockedAchievementsCount == 1
                  ? '🏆 1 logro desbloqueado'
                  : '🏆 ${data.unlockedAchievementsCount} logros desbloqueados',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final ResultItem result;

  const _ResultCard({
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: result.isCorrect ? AppCardType.reward : AppCardType.normal,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${result.isCorrect ? '✅' : '❌'} ${result.question}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 16),
          _AnswerRow(
            label: 'Tu respuesta',
            value: result.userAnswerText,
          ),
          const SizedBox(height: 8),
          _AnswerRow(
            label: 'Respuesta correcta',
            value: result.correctAnswerText,
          ),
          const SizedBox(height: 14),
          Text(
            result.explanation,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            result.points > 0 ? '+${result.points} puntos' : '0 puntos',
            style: TextStyle(
              color: result.points > 0 ? AppColors.gold : AppColors.textSecondary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  final String label;
  final String value;

  const _AnswerRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label:',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}