import 'models/scoring_result.dart';

class ScoringService {
  const ScoringService();

  ScoringResult calculateDailyQuestionPoints({
    required bool isCorrect,
    required String difficulty,
    double? communityAccuracy,
  }) {
    if (!isCorrect) {
      return ScoringResult.empty();
    }

    final basePoints = _basePointsForDifficulty(difficulty);
    final difficultyBonus = _communityDifficultyBonus(communityAccuracy);

    return ScoringResult.fromParts(
      basePoints: basePoints,
      difficultyBonus: difficultyBonus,
    );
  }

  ScoringResult calculateDailyCompletionBonus({
    required int correctAnswers,
    required int totalQuestions,
    required int currentStreak,
  }) {
    if (totalQuestions <= 0) {
      return ScoringResult.empty();
    }

    final completionBonus = totalQuestions >= 3 ? 5 : 0;
    final perfectBonus = correctAnswers == totalQuestions ? 10 : 0;
    final streakBonus = _streakBonus(currentStreak);

    return ScoringResult.fromParts(
      completionBonus: completionBonus,
      perfectBonus: perfectBonus,
      streakBonus: streakBonus,
    );
  }

  ScoringResult calculateChallengePoints({
    required bool won,
    required String difficulty,
    bool isRevenge = false,
  }) {
    if (!won) {
      return const ScoringResult(
        totalPoints: 2,
        challengeBonus: 2,
      );
    }

    final challengeBonus = switch (difficulty.toLowerCase()) {
      'easy' => 10,
      'medium' => 12,
      'hard' => 15,
      'expert' => 20,
      _ => 12,
    };

    return ScoringResult.fromParts(
      challengeBonus: isRevenge ? challengeBonus + 3 : challengeBonus,
    );
  }

  int calculateWeeklyReward({
    required int position,
  }) {
    if (position == 1) return 30;
    if (position == 2) return 20;
    if (position == 3) return 10;
    if (position <= 10) return 5;

    return 0;
  }

  int calculateMissionReward({
    required int baseReward,
  }) {
    if (baseReward < 0) return 0;

    return baseReward;
  }

  int _basePointsForDifficulty(String difficulty) {
    return switch (difficulty.toLowerCase()) {
      'easy' => 5,
      'medium' => 8,
      'hard' => 12,
      'expert' => 18,
      _ => 8,
    };
  }

  int _communityDifficultyBonus(double? communityAccuracy) {
    if (communityAccuracy == null) return 0;

    if (communityAccuracy < 20) return 8;
    if (communityAccuracy < 50) return 5;
    if (communityAccuracy < 80) return 2;

    return 0;
  }

  int _streakBonus(int currentStreak) {
    if (currentStreak >= 30) return 10;
    if (currentStreak >= 14) return 8;
    if (currentStreak >= 7) return 5;
    if (currentStreak >= 3) return 2;

    return 0;
  }
}