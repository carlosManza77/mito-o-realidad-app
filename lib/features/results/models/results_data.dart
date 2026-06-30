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
    if (totalQuestions == 0) return 0;
    return correctAnswers / totalQuestions;
  }

  String get headline {
    if (successRate == 1) return '¡Perfecto!';
    if (successRate >= 0.66) return '¡Muy bien!';
    if (successRate >= 0.33) return 'Buen intento';
    return 'Mañana remontamos';
  }

  String get emoji {
    if (successRate == 1) return '🎉';
    if (successRate >= 0.66) return '🔥';
    if (successRate >= 0.33) return '💪';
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
  final String questionId;
  final String categoryId;
  final String categoryName;
  final String difficulty;

  const ResultItem({
    required this.question,
    required this.userAnswer,
    required this.correctAnswer,
    required this.explanation,
    required this.points,
    required this.questionId,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
  });

  bool get isCorrect => userAnswer == correctAnswer;

  String get userAnswerText => userAnswer ? 'REALIDAD' : 'MITO';

  String get correctAnswerText => correctAnswer ? 'REALIDAD' : 'MITO';
}