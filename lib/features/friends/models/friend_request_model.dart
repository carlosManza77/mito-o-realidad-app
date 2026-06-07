import 'package:cloud_firestore/cloud_firestore.dart';

class FriendRequestModel {
  final String id;

  final String fromUserId;
  final String fromUsername;
  final String fromAvatar;

  final String toUserId;
  final String toUsername;
  final String toAvatar;

  final String status;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const FriendRequestModel({
    required this.id,
    required this.fromUserId,
    required this.fromUsername,
    required this.fromAvatar,
    required this.toUserId,
    required this.toUsername,
    required this.toAvatar,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == FriendRequestStatus.pending;

  factory FriendRequestModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('La solicitud de amistad no existe.');
    }

    return FriendRequestModel(
      id: document.id,
      fromUserId: data['fromUserId'] ?? '',
      fromUsername: data['fromUsername'] ?? 'Usuario',
      fromAvatar: data['fromAvatar'] ?? 'owl',
      toUserId: data['toUserId'] ?? '',
      toUsername: data['toUsername'] ?? 'Usuario',
      toAvatar: data['toAvatar'] ?? 'owl',
      status: data['status'] ?? FriendRequestStatus.pending,
      createdAt: _timestampToDateTime(data['createdAt']),
      updatedAt: _timestampToDateTime(data['updatedAt']),
    );
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}

class FriendRequestStatus {
  static const String pending = 'pending';
  static const String accepted = 'accepted';
  static const String rejected = 'rejected';

  const FriendRequestStatus._();
}