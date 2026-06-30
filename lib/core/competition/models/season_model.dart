import 'package:cloud_firestore/cloud_firestore.dart';

class SeasonModel {
  final String id;
  final String name;
  final String theme;
  final String status;
  final List<String> categories;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool weeklyRewardsEnabled;
  final bool categoryTitlesEnabled;
  final bool missionsEnabled;

  const SeasonModel({
    required this.id,
    required this.name,
    required this.theme,
    required this.status,
    required this.categories,
    required this.startsAt,
    required this.endsAt,
    required this.weeklyRewardsEnabled,
    required this.categoryTitlesEnabled,
    required this.missionsEnabled,
  });

  bool get isActive => status == SeasonStatus.active;

  factory SeasonModel.empty() {
    return const SeasonModel(
      id: '',
      name: 'Temporada',
      theme: 'General',
      status: SeasonStatus.upcoming,
      categories: [],
      startsAt: null,
      endsAt: null,
      weeklyRewardsEnabled: false,
      categoryTitlesEnabled: false,
      missionsEnabled: false,
    );
  }

  factory SeasonModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('Temporada inválida.');
    }

    final rules = data['rules'];

    return SeasonModel(
      id: document.id,
      name: _readString(data['name'], fallback: 'Temporada'),
      theme: _readString(data['theme'], fallback: 'General'),
      status: _readString(data['status'], fallback: SeasonStatus.upcoming),
      categories: _readStringList(data['categories']),
      startsAt: _timestampToDateTime(data['startsAt']),
      endsAt: _timestampToDateTime(data['endsAt']),
      weeklyRewardsEnabled: _readBoolFromMap(
        rules,
        'weeklyRewardsEnabled',
      ),
      categoryTitlesEnabled: _readBoolFromMap(
        rules,
        'categoryTitlesEnabled',
      ),
      missionsEnabled: _readBoolFromMap(
        rules,
        'missionsEnabled',
      ),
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

  static List<String> _readStringList(dynamic value) {
    if (value is! List) {
      return [];
    }

    return value
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }

  static bool _readBoolFromMap(dynamic value, String key) {
    if (value is Map && value[key] is bool) {
      return value[key] as bool;
    }

    return false;
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}

class SeasonStatus {
  static const String upcoming = 'upcoming';
  static const String active = 'active';
  static const String finished = 'finished';

  const SeasonStatus._();
}