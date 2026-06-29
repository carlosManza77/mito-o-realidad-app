import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotificationModel {
  final String id;
  final String type;
  final String title;
  final String message;
  final String route;
  final String? relatedId;
  final bool read;
  final DateTime? createdAt;

  const AppNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.route,
    required this.relatedId,
    required this.read,
    required this.createdAt,
  });

  factory AppNotificationModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('Notificación inválida.');
    }

    return AppNotificationModel(
      id: document.id,
      type: data['type'] as String? ?? 'info',
      title: data['title'] as String? ?? '',
      message: data['message'] as String? ?? '',
      route: data['route'] as String? ?? 'home',
      relatedId: data['relatedId'] as String?,
      read: data['read'] == true,
      createdAt: _timestampToDateTime(data['createdAt']),
    );
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}