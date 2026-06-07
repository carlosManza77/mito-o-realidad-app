import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfileModel {
  final String id;
  final String username;
  final String normalizedUsername;

  final String avatar;
  final String avatarFrame;

  final int points;
  final int weeklyPoints;
  final int monthlyPoints;

  final int streak;
  final int bestStreak;

  final int elo;
  final String league;

  final int globalRank;
  final int friendsRank;
  final int friendsCount;

  final int gamesPlayed;
  final int correctAnswers;
  final int incorrectAnswers;
  final int challengesSent;
  final int challengesReceived;
  final int challengesWon;
  final int challengesLost;

  final String? lastPlayedGameDay;
  final String? lastChallengeSentGameDay;

  final bool anonymous;

  final bool notificationsEnabled;
  final bool challengeNotificationsEnabled;
  final bool friendNotificationsEnabled;
  final bool streakNotificationsEnabled;

  final bool premium;

  const UserProfileModel({
    required this.id,
    required this.username,
    required this.normalizedUsername,
    required this.avatar,
    required this.avatarFrame,
    required this.points,
    required this.weeklyPoints,
    required this.monthlyPoints,
    required this.streak,
    required this.bestStreak,
    required this.elo,
    required this.league,
    required this.globalRank,
    required this.friendsRank,
    required this.friendsCount,
    required this.gamesPlayed,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.challengesSent,
    required this.challengesReceived,
    required this.challengesWon,
    required this.challengesLost,
    required this.lastPlayedGameDay,
    required this.lastChallengeSentGameDay,
    required this.anonymous,
    required this.notificationsEnabled,
    required this.challengeNotificationsEnabled,
    required this.friendNotificationsEnabled,
    required this.streakNotificationsEnabled,
    required this.premium,
  });

  factory UserProfileModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('El usuario no existe.');
    }

    return UserProfileModel(
      id: data['id'] ?? document.id,
      username: data['username'] ?? 'Usuario',
      normalizedUsername: data['normalizedUsername'] ?? '',
      avatar: data['avatar'] ?? 'owl',
      avatarFrame: data['avatarFrame'] ?? 'none',
      points: data['points'] ?? 0,
      weeklyPoints: data['weeklyPoints'] ?? 0,
      monthlyPoints: data['monthlyPoints'] ?? 0,
      streak: data['streak'] ?? 0,
      bestStreak: data['bestStreak'] ?? 0,
      elo: data['elo'] ?? 1000,
      league: data['league'] ?? 'Bronce',
      globalRank: data['globalRank'] ?? 0,
      friendsRank: data['friendsRank'] ?? 0,
      friendsCount: data['friendsCount'] ?? 0,
      gamesPlayed: data['gamesPlayed'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      incorrectAnswers: data['incorrectAnswers'] ?? 0,
      challengesSent: data['challengesSent'] ?? 0,
      challengesReceived: data['challengesReceived'] ?? 0,
      challengesWon: data['challengesWon'] ?? 0,
      challengesLost: data['challengesLost'] ?? 0,
      lastPlayedGameDay: data['lastPlayedGameDay'],
      lastChallengeSentGameDay: data['lastChallengeSentGameDay'],
      anonymous: data['anonymous'] ?? true,
      notificationsEnabled: data['notificationsEnabled'] ?? false,
      challengeNotificationsEnabled:
      data['challengeNotificationsEnabled'] ?? true,
      friendNotificationsEnabled: data['friendNotificationsEnabled'] ?? true,
      streakNotificationsEnabled: data['streakNotificationsEnabled'] ?? true,
      premium: data['premium'] ?? false,
    );
  }
}