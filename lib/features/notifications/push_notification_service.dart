import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PushNotificationService {
  const PushNotificationService();

  static const String channelId = 'high_importance_channel';
  static const String channelName = 'Notificaciones importantes';
  static const String channelDescription =
      'Resultados, desafíos, amigos, logros y avisos importantes.';

  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  static bool _localNotificationsInitialized = false;
  static bool _foregroundListenerInitialized = false;
  static bool _tokenRefreshListenerInitialized = false;

  Future<void> initializeForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    await _initializeLocalNotifications();
    await _requestPermission();
    await _saveCurrentToken(user.uid);
    _listenTokenRefresh();
    _listenForegroundMessages();
  }

  Future<void> _initializeLocalNotifications() async {
    if (_localNotificationsInitialized) {
      return;
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      initializationSettings,
    );

    const androidChannel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.high,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    _localNotificationsInitialized = true;
  }

  Future<void> _requestPermission() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _saveCurrentToken(String userId) async {
    final token = await FirebaseMessaging.instance.getToken();

    if (token == null || token.isEmpty) {
      return;
    }

    await _saveToken(
      userId: userId,
      token: token,
    );
  }

  void _listenTokenRefresh() {
    if (_tokenRefreshListenerInitialized) {
      return;
    }

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        return;
      }

      await _saveToken(
        userId: user.uid,
        token: newToken,
      );
    });

    _tokenRefreshListenerInitialized = true;
  }

  void _listenForegroundMessages() {
    if (_foregroundListenerInitialized) {
      return;
    }

    FirebaseMessaging.onMessage.listen((message) async {
      final notification = message.notification;

      final title =
          notification?.title ?? message.data['title'] ?? 'Mito o Realidad';

      final body = notification?.body ??
          message.data['body'] ??
          message.data['message'] ??
          'Tienes una nueva notificación.';

      await _localNotifications.show(
        message.hashCode,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    });

    _foregroundListenerInitialized = true;
  }

  Future<void> _saveToken({
    required String userId,
    required String token,
  }) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).set(
      {
        'fcmTokens': FieldValue.arrayUnion([token]),
        'lastFcmToken': token,
        'notificationsEnabled': true,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}