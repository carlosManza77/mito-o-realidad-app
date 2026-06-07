class UserModel {
  final String id;
  final String nickname;
  final int points;
  final int streak;
  final int bestStreak;
  final int elo;
  final String league;
  final bool anonymous;

  const UserModel({
    required this.id,
    required this.nickname,
    required this.points,
    required this.streak,
    required this.bestStreak,
    required this.elo,
    required this.league,
    required this.anonymous,
  });
}