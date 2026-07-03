import 'daily_question_progress_event.dart';

class DailyResultsProgressEvent {
  final String userId;
  final String username;
  final String avatar;
  final String gameDay;
  final List<DailyQuestionProgressEvent> questionEvents;
  final int correctAnswers;
  final int totalQuestions;
  final int currentStreak;

  const DailyResultsProgressEvent({
    required this.userId,
    required this.username,
    required this.avatar,
    required this.gameDay,
    required this.questionEvents,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.currentStreak,
  });

  bool get isPerfectDay {
    return totalQuestions > 0 && correctAnswers == totalQuestions;
  }
}