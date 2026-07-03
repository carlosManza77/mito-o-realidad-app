import 'package:cloud_firestore/cloud_firestore.dart';

class CompetitionRankingUser {
  final String userId;
  final String username;
  final String avatar;

  final int points;

  final int questionsAnswered;
  final int questionsCorrect;
  final int dailyGamesPlayed;

  final int position;

  final DateTime? updatedAt;

  const CompetitionRankingUser({
    required this.userId,
    required this.username,
    required this.avatar,
    required this.points,
    required this.questionsAnswered,
    required this.questionsCorrect,
    required this.dailyGamesPlayed,
    required this.position,
    required this.updatedAt,
  });

  double get accuracy {
    if (questionsAnswered == 0) {
      return 0;
    }

    return questionsCorrect / questionsAnswered;
  }

  factory CompetitionRankingUser.fromMap({
    required String id,
    required Map<String, dynamic> data,
    required int position,
    required String pointsField,
  }) {
    return CompetitionRankingUser(
      userId: _readString(
        data['userId'],
        fallback: id,
      ),
      username: _readString(
        data['username'],
        fallback: 'Usuario',
      ),
      avatar: _readString(
        data['avatar'],
        fallback: 'owl',
      ),
      points: _readInt(data[pointsField]),
      questionsAnswered: _readInt(
        data['questionsAnswered'],
      ),
      questionsCorrect: _readInt(
        data['questionsCorrect'],
      ),
      dailyGamesPlayed: _readInt(
        data['dailyGamesPlayed'],
      ),
      position: position,
      updatedAt: _timestampToDateTime(
        data['updatedAt'],
      ),
    );
  }

  static String _readString(
      dynamic value, {
        required String fallback,
      }) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return fallback;
  }

  static int _readInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return 0;
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}