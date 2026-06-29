import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/game_day/game_day_service.dart';
import 'app_notification_service.dart';

class NotificationEngine {
  const NotificationEngine();

  static const GameDayService _gameDayService = GameDayService();
  static const AppNotificationService _notificationService =
  AppNotificationService();

  Future<void> sync({
    required String userId,
  }) async {
    await _syncYesterdayResults(userId: userId);
  }

  Future<void> _syncYesterdayResults({
    required String userId,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final yesterday = _gameDayService.getYesterdayGameDay();

    final userAnswerDoc = await firestore
        .collection('users')
        .doc(userId)
        .collection('daily_answers')
        .doc(yesterday)
        .get();

    if (!userAnswerDoc.exists) {
      return;
    }

    final questionsDoc =
    await firestore.collection('daily_questions').doc(yesterday).get();

    if (!questionsDoc.exists) {
      return;
    }

    await _notificationService.createNotification(
      userId: userId,
      type: 'results_available',
      title: 'Ya están tus resultados 🎉',
      message: 'Descubre cuántos puntos has ganado y qué respondió la comunidad.',
      route: 'results',
      relatedId: yesterday,
      notificationId: 'results_available_$yesterday',
    );
  }
}