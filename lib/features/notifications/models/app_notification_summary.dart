class AppNotificationSummary {
  final int pendingFriendRequests;
  final int pendingChallenges;

  const AppNotificationSummary({
    required this.pendingFriendRequests,
    required this.pendingChallenges,
  });

  int get total => pendingFriendRequests + pendingChallenges;

  bool get hasNotifications => total > 0;
}