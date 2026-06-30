class ScoringResult {
  final int totalPoints;
  final int basePoints;
  final int difficultyBonus;
  final int completionBonus;
  final int perfectBonus;
  final int streakBonus;
  final int challengeBonus;
  final int missionBonus;

  const ScoringResult({
    required this.totalPoints,
    this.basePoints = 0,
    this.difficultyBonus = 0,
    this.completionBonus = 0,
    this.perfectBonus = 0,
    this.streakBonus = 0,
    this.challengeBonus = 0,
    this.missionBonus = 0,
  });

  factory ScoringResult.empty() {
    return const ScoringResult(
      totalPoints: 0,
    );
  }

  factory ScoringResult.fromParts({
    int basePoints = 0,
    int difficultyBonus = 0,
    int completionBonus = 0,
    int perfectBonus = 0,
    int streakBonus = 0,
    int challengeBonus = 0,
    int missionBonus = 0,
  }) {
    final totalPoints = basePoints +
        difficultyBonus +
        completionBonus +
        perfectBonus +
        streakBonus +
        challengeBonus +
        missionBonus;

    return ScoringResult(
      totalPoints: totalPoints,
      basePoints: basePoints,
      difficultyBonus: difficultyBonus,
      completionBonus: completionBonus,
      perfectBonus: perfectBonus,
      streakBonus: streakBonus,
      challengeBonus: challengeBonus,
      missionBonus: missionBonus,
    );
  }
}