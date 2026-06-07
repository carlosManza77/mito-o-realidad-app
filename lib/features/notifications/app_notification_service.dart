import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

    final firestore = FirebaseFirestore.instance;

    final friendRequestsSnapshot = await firestore
        .collection('friend_requests')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();

    final challengesSnapshot = await firestore
        .collection('friend_challenges')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();

    return AppNotificationSummary(
      pendingFriendRequests: friendRequestsSnapshot.docs.length,
      pendingChallenges: challengesSnapshot.docs.length,
    );
  }
}