import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/game_day/game_day_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_screen.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  static const int pointsPerCorrectAnswer = 10;
  static const GameDayService _gameDayService = GameDayService();

  String _calculateLeague(int points) {
    if (points >= 500) {
      return 'Diamante';
    }

    if (points >= 250) {
      return 'Oro';
    }

    if (points >= 100) {
      return 'Plata';
    }

    return 'Bronce';
  }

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

    final rawAnswers = userAnswerData['answers'] as List<dynamic>? ?? [];
    final rawQuestions = questionsData['questions'] as List<dynamic>? ?? [];

    final questionsById = <String, Map<String, dynamic>>{};

    for (final rawQuestion in rawQuestions) {
      final question = Map<String, dynamic>.from(rawQuestion as Map);
      questionsById[question['id']] = question;
    }

    final results = <ResultItem>[];

    for (final rawAnswer in rawAnswers) {
      final answerMap = Map<String, dynamic>.from(rawAnswer as Map);
      final questionId = answerMap['questionId'] ?? '';
      final question = questionsById[questionId];

      if (question == null) {
        continue;
      }

      final userAnswer = answerMap['answer'] == true;
      final correctAnswer = question['correctAnswer'] == true;
      final isCorrect = userAnswer == correctAnswer;

      results.add(
        ResultItem(
          question: question['question'] ?? '',
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
          explanation: question['explanation'] ?? '',
          points: isCorrect ? pointsPerCorrectAnswer : 0,
        ),
      );
    }

    final totalPoints = results.fold<int>(
      0,
          (total, result) => total + result.points,
    );

    final pointsProcessed = userAnswerData['pointsProcessed'] == true;

    if (!pointsProcessed) {
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final freshAnswerDoc = await transaction.get(userAnswerRef);
        final freshAnswerData = freshAnswerDoc.data();

        if (freshAnswerData == null) {
          return;
        }

        final alreadyProcessed =
            freshAnswerData['pointsProcessed'] == true;

        if (alreadyProcessed) {
          return;
        }

        final userDoc = await transaction.get(userRef);

        final currentPoints =
        (userDoc.data()?['points'] ?? 0) as int;

        final newPoints = currentPoints + totalPoints;

        transaction.update(userRef, {
          'points': newPoints,
          'league': _calculateLeague(newPoints),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(userAnswerRef, {
          'pointsProcessed': true,
          'pointsEarned': totalPoints,
          'processedAt': FieldValue.serverTimestamp(),
        });
      });
    }

    return ResultsData(
      date: yesterday,
      results: results,
      totalPoints: totalPoints,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ResultsData>(
      future: _loadResults(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppScreen(
            title: 'Resultados',
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const _MessagePage(
            icon: '⚠️',
            title: 'No se pudieron cargar los resultados',
            message: 'Inténtalo de nuevo más tarde.',
          );
        }

        final data = snapshot.data!;

        if (data.results.isEmpty) {
          return _MessagePage(
            icon: '🕒',
            title: 'Aún no hay resultados',
            message:
            'No encontramos una partida completada para el día ${data.date}. Juega hoy y vuelve mañana para ver tus resultados.',
          );
        }

        final correctAnswers =
            data.results.where((result) => result.isCorrect).length;

        return AppScreen(
          title: 'Resultados',
          child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Resultados de ayer',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Resultados reales del día ${data.date}.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 24),
                _SummaryCard(
                  correctAnswers: correctAnswers,
                  totalQuestions: data.results.length,
                  totalPoints: data.totalPoints,
                ),
                const SizedBox(height: 24),
                ...data.results.map(
                      (result) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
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

  const ResultsData({
    required this.date,
    required this.results,
    required this.totalPoints,
  });

  factory ResultsData.empty({
    required String date,
  }) {
    return ResultsData(
      date: date,
      results: const [],
      totalPoints: 0,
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

class _SummaryCard extends StatelessWidget {
  final int correctAnswers;
  final int totalQuestions;
  final int totalPoints;

  const _SummaryCard({
    required this.correctAnswers,
    required this.totalQuestions,
    required this.totalPoints,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primary.withAlpha(90),
        ),
      ),
      child: Column(
        children: [
          Text(
            '$correctAnswers/$totalQuestions',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 42,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'aciertos',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '+$totalPoints puntos',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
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
    final icon = result.isCorrect ? '✅' : '❌';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$icon ${result.question}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 18),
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
              color: result.points > 0
                  ? AppColors.gold
                  : AppColors.textSecondary,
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

class _MessagePage extends StatelessWidget {
  final String icon;
  final String title;
  final String message;

  const _MessagePage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Resultados',
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
            children: [
              const Spacer(),
              Text(
                icon,
                style: const TextStyle(fontSize: 76),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
    );
  }
}