class DailyQuestionProgressEvent {
  final String userId;
  final String username;
  final String avatar;
  final String categoryId;
  final String categoryName;
  final String difficulty;
  final bool isCorrect;
  final double? communityAccuracy;

  const DailyQuestionProgressEvent({
    required this.userId,
    required this.username,
    required this.avatar,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
    required this.isCorrect,
    this.communityAccuracy,
  });
}