import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models/app_notification_model.dart';
import 'models/app_notification_summary.dart';

class AppNotificationService {
  const AppNotificationService();

  Future<AppNotificationSummary> getSummary() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const AppNotificationSummary(
        pendingFriendRequests: 0,
        pendingChallenges: 0,
      );
    }

    final unreadSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .get();

    final unreadCount = unreadSnapshot.docs.length;

    return AppNotificationSummary(
      pendingFriendRequests: unreadCount,
      pendingChallenges: 0,
    );
  }

  Future<List<AppNotificationModel>> getNotifications() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return [];
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();

    return snapshot.docs
        .map((document) => AppNotificationModel.fromFirestore(document))
        .toList();
  }

  Future<void> createNotification({
    required String userId,
    required String type,
    required String title,
    required String message,
    required String route,
    String? relatedId,
    String? notificationId,
  }) async {
    final notificationsRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notifications');

    final docRef = notificationId == null
        ? notificationsRef.doc()
        : notificationsRef.doc(notificationId);

    final existingDoc = await docRef.get();

    if (existingDoc.exists) {
      await docRef.set(
        {
          'type': type,
          'title': title,
          'message': message,
          'route': route,
          'relatedId': relatedId,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return;
    }

    await docRef.set({
      'type': type,
      'title': title,
      'message': message,
      'route': route,
      'relatedId': relatedId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAsRead({
    required String notificationId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .doc(notificationId)
        .update({
      'read': true,
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    final notificationsRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications');

    final unreadSnapshot =
    await notificationsRef.where('read', isEqualTo: false).get();

    if (unreadSnapshot.docs.isEmpty) {
      return;
    }

    final batch = FirebaseFirestore.instance.batch();

    for (final doc in unreadSnapshot.docs) {
      batch.update(doc.reference, {
        'read': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }
}