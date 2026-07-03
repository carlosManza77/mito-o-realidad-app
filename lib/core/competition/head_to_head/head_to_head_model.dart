import 'package:cloud_firestore/cloud_firestore.dart';

class HeadToHeadModel {
  final String pairId;
  final List<String> users;
  final Map<String, HeadToHeadUserProfile> userProfiles;
  final Map<String, int> winsByUser;
  final String? lastWinnerUserId;
  final int totalChallenges;
  final DateTime? lastChallengeAt;
  final DateTime? updatedAt;

  const HeadToHeadModel({
    required this.pairId,
    required this.users,
    required this.userProfiles,
    required this.winsByUser,
    required this.lastWinnerUserId,
    required this.totalChallenges,
    required this.lastChallengeAt,
    required this.updatedAt,
  });

  int winsFor(String userId) {
    return winsByUser[userId] ?? 0;
  }

  HeadToHeadUserProfile? profileFor(String userId) {
    return userProfiles[userId];
  }

  factory HeadToHeadModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('Historial cara a cara inválido.');
    }

    return HeadToHeadModel(
      pairId: _readString(data['pairId'], fallback: document.id),
      users: _readStringList(data['users']),
      userProfiles: _readProfiles(data['userProfiles']),
      winsByUser: _readWins(data['winsByUser']),
      lastWinnerUserId: _readNullableString(data['lastWinnerUserId']),
      totalChallenges: _readInt(data['totalChallenges']),
      lastChallengeAt: _timestampToDateTime(data['lastChallengeAt']),
      updatedAt: _timestampToDateTime(data['updatedAt']),
    );
  }

  static Map<String, HeadToHeadUserProfile> _readProfiles(dynamic value) {
    if (value is! Map) return {};

    final profiles = <String, HeadToHeadUserProfile>{};

    value.forEach((key, rawProfile) {
      if (key is! String || rawProfile is! Map) return;

      profiles[key] = HeadToHeadUserProfile(
        userId: key,
        username: _readString(rawProfile['username'], fallback: 'Usuario'),
        avatar: _readString(rawProfile['avatar'], fallback: 'owl'),
      );
    });

    return profiles;
  }

  static Map<String, int> _readWins(dynamic value) {
    if (value is! Map) return {};

    final wins = <String, int>{};

    value.forEach((key, rawValue) {
      if (key is String) {
        wins[key] = _readInt(rawValue);
      }
    });

    return wins;
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .toList();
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

  static String? _readNullableString(dynamic value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return null;
  }
}

class HeadToHeadUserProfile {
  final String userId;
  final String username;
  final String avatar;

  const HeadToHeadUserProfile({
    required this.userId,
    required this.username,
    required this.avatar,
  });
}