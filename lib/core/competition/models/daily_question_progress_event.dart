class DailyQuestionProgressEvent {
  final String userId;
  final String categoryId;
  final String categoryName;
  final String difficulty;
  final bool isCorrect;
  final double? communityAccuracy;

  const DailyQuestionProgressEvent({
    required this.userId,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
    required this.isCorrect,
    this.communityAccuracy,
  });
}