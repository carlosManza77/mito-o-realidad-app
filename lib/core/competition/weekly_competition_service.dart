import 'package:cloud_firestore/cloud_firestore.dart';

import 'models/weekly_competition_model.dart';

class WeeklyCompetitionService {
  const WeeklyCompetitionService();

  Future<WeeklyCompetitionModel> loadCurrentWeek() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('weekly_competitions')
        .where('status', isEqualTo: WeeklyCompetitionStatus.active)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return WeeklyCompetitionModel.empty();
    }

    return WeeklyCompetitionModel.fromFirestore(snapshot.docs.first);
  }

  String currentWeekId({
    DateTime? date,
  }) {
    final value = date ?? DateTime.now();
    final monday = value.subtract(Duration(days: value.weekday - 1));
    final weekNumber = _weekNumber(monday);

    return '${monday.year}-W${weekNumber.toString().padLeft(2, '0')}';
  }

  bool isWeekFinished(WeeklyCompetitionModel week) {
    final endsAt = week.endsAt;

    if (endsAt == null) {
      return false;
    }

    return endsAt.isBefore(DateTime.now());
  }

  int _weekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year);
    final daysOffset = firstDayOfYear.weekday - 1;
    final firstMonday = firstDayOfYear.subtract(Duration(days: daysOffset));
    final difference = date.difference(firstMonday).inDays;

    return (difference ~/ 7) + 1;
  }
}