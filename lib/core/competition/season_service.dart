import 'package:cloud_firestore/cloud_firestore.dart';

import 'models/season_model.dart';

class SeasonService {
  const SeasonService();

  Future<SeasonModel> loadCurrentSeason() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('seasons')
        .where('status', isEqualTo: SeasonStatus.active)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return SeasonModel.empty();
    }

    return SeasonModel.fromFirestore(snapshot.docs.first);
  }

  String currentMonthSeasonId({
    DateTime? date,
  }) {
    final value = date ?? DateTime.now();

    final year = value.year.toString();
    final month = value.month.toString().padLeft(2, '0');

    return '$year-$month';
  }

  bool isSeasonFinished(SeasonModel season) {
    final endsAt = season.endsAt;

    if (endsAt == null) {
      return false;
    }

    return endsAt.isBefore(DateTime.now());
  }
}