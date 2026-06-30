class DailyGameCompletedProgressEvent {
  final String userId;
  final int totalQuestions;
  final int correctAnswers;
  final int currentStreak;

  const DailyGameCompletedProgressEvent({
    required this.userId,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.currentStreak,
  });

  bool get isPerfectDay {
    return totalQuestions > 0 && correctAnswers == totalQuestions;
  }
}