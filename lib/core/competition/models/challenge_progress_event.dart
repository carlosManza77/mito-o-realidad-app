class ChallengeProgressEvent {
  final String winnerUserId;
  final String winnerUsername;
  final String winnerAvatar;

  final String loserUserId;
  final String loserUsername;
  final String loserAvatar;

  final String categoryId;
  final String categoryName;
  final String difficulty;
  final int points;

  const ChallengeProgressEvent({
    required this.winnerUserId,
    required this.winnerUsername,
    required this.winnerAvatar,
    required this.loserUserId,
    required this.loserUsername,
    required this.loserAvatar,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
    required this.points,
  });
}