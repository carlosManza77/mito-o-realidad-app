import 'package:cloud_firestore/cloud_firestore.dart';

class CompetitionRepository {
  const CompetitionRepository();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> userRef(String userId) {
    return _firestore.collection('users').doc(userId);
  }

  DocumentReference<Map<String, dynamic>> userStatsRef(String userId) {
    return _firestore.collection('user_stats').doc(userId);
  }

  DocumentReference<Map<String, dynamic>> userCategoryStatsRef({
    required String userId,
    required String categoryId,
  }) {
    return _firestore
        .collection('user_category_stats')
        .doc(userId)
        .collection('categories')
        .doc(categoryId);
  }

  DocumentReference<Map<String, dynamic>> seasonParticipantRef({
    required String seasonId,
    required String userId,
  }) {
    return _firestore
        .collection('season_participants')
        .doc(seasonId)
        .collection('users')
        .doc(userId);
  }

  DocumentReference<Map<String, dynamic>> weeklyRankingRef({
    required String weekId,
    required String userId,
  }) {
    return _firestore
        .collection('weekly_rankings')
        .doc(weekId)
        .collection('users')
        .doc(userId);
  }

  DocumentReference<Map<String, dynamic>> categoryRankingRef({
    required String periodId,
    required String categoryId,
    required String userId,
  }) {
    return _firestore
        .collection('category_rankings')
        .doc(periodId)
        .collection('categories')
        .doc(categoryId)
        .collection('users')
        .doc(userId);
  }

  DocumentReference<Map<String, dynamic>> headToHeadRef({
    required String pairId,
  }) {
    return _firestore.collection('head_to_head').doc(pairId);
  }

  CollectionReference<Map<String, dynamic>> seasonsRef() {
    return _firestore.collection('seasons');
  }

  CollectionReference<Map<String, dynamic>> weeklyCompetitionsRef() {
    return _firestore.collection('weekly_competitions');
  }

  WriteBatch batch() => _firestore.batch();
}