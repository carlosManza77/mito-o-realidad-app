class HeadToHeadSummary {
  final int currentUserWins;
  final int otherUserWins;
  final int totalChallenges;
  final String? lastWinnerUserId;

  const HeadToHeadSummary({
    required this.currentUserWins,
    required this.otherUserWins,
    required this.totalChallenges,
    required this.lastWinnerUserId,
  });

  bool get hasChallenges => totalChallenges > 0;
}