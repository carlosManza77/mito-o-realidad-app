import 'package:cloud_firestore/cloud_firestore.dart';

class WeeklyCompetitionModel {
  final String id;
  final String seasonId;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int firstReward;
  final int secondReward;
  final int thirdReward;
  final int top10Reward;

  const WeeklyCompetitionModel({
    required this.id,
    required this.seasonId,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.firstReward,
    required this.secondReward,
    required this.thirdReward,
    required this.top10Reward,
  });

  bool get isActive => status == WeeklyCompetitionStatus.active;

  factory WeeklyCompetitionModel.empty() {
    return const WeeklyCompetitionModel(
      id: '',
      seasonId: '',
      status: WeeklyCompetitionStatus.upcoming,
      startsAt: null,
      endsAt: null,
      firstReward: 30,
      secondReward: 20,
      thirdReward: 10,
      top10Reward: 5,
    );
  }

  factory WeeklyCompetitionModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('Semana competitiva inválida.');
    }

    final rewards = data['rewards'];

    return WeeklyCompetitionModel(
      id: document.id,
      seasonId: _readString(data['seasonId'], fallback: ''),
      status: _readString(
        data['status'],
        fallback: WeeklyCompetitionStatus.upcoming,
      ),
      startsAt: _timestampToDateTime(data['startsAt']),
      endsAt: _timestampToDateTime(data['endsAt']),
      firstReward: _readIntFromMap(rewards, 'first', fallback: 30),
      secondReward: _readIntFromMap(rewards, 'second', fallback: 20),
      thirdReward: _readIntFromMap(rewards, 'third', fallback: 10),
      top10Reward: _readIntFromMap(rewards, 'top10', fallback: 5),
    );
  }

  static String _readString(
      dynamic value, {
        required String fallback,
      }) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }

    return fallback;
  }

  static int _readIntFromMap(
      dynamic value,
      String key, {
        required int fallback,
      }) {
    if (value is Map && value[key] is int) {
      return value[key] as int;
    }

    if (value is Map && value[key] is num) {
      return (value[key] as num).toInt();
    }

    return fallback;
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}

class WeeklyCompetitionStatus {
  static const String upcoming = 'upcoming';
  static const String active = 'active';
  static const String finished = 'finished';

  const WeeklyCompetitionStatus._();
}