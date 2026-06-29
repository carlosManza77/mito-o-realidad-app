import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_screen.dart';
import 'app_notification_service.dart';
import 'models/app_notification_model.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const AppNotificationService _notificationService =
  AppNotificationService();

  late Future<List<AppNotificationModel>> _notificationsFuture;

  @override
  void initState() {
    super.initState();
    _notificationsFuture = _notificationService.getNotifications();
  }

  Future<void> _refresh() async {
    setState(() {
      _notificationsFuture = _notificationService.getNotifications();
    });

    await _notificationsFuture;
  }

  Future<void> _markAllAsRead() async {
    await _notificationService.markAllAsRead();
    await _refresh();
  }

  Future<void> _openNotification(AppNotificationModel notification) async {
    if (!notification.read) {
      await _notificationService.markAsRead(
        notificationId: notification.id,
      );

      await _refresh();
    }

    if (!mounted) return;

    Navigator.pop(context, notification.route);
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Notificaciones',
      action: TextButton(
        onPressed: _markAllAsRead,
        child: const Text(
          'OK',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      child: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: const Color(0xFF161B22),
        onRefresh: _refresh,
        child: FutureBuilder<List<AppNotificationModel>>(
          future: _notificationsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AppLoading(
                message: 'Cargando tus avisos...',
              );
            }

            if (snapshot.hasError) {
              return const AppEmptyState(
                icon: '⚠️',
                title: 'No se pudieron cargar',
                message: 'Inténtalo de nuevo más tarde.',
              );
            }

            final notifications = snapshot.data ?? [];

            if (notifications.isEmpty) {
              return const AppEmptyState(
                icon: '🔔',
                title: 'Sin notificaciones',
                message: 'Cuando ocurra algo importante aparecerá aquí.',
              );
            }

            final unreadCount =
                notifications.where((notification) => !notification.read).length;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _NotificationsHeader(
                  totalCount: notifications.length,
                  unreadCount: unreadCount,
                ),
                const SizedBox(height: 22),
                ...notifications.map(
                      (notification) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _NotificationCard(
                      notification: notification,
                      onTap: () => _openNotification(notification),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NotificationsHeader extends StatelessWidget {
  final int totalCount;
  final int unreadCount;

  const _NotificationsHeader({
    required this.totalCount,
    required this.unreadCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: unreadCount > 0
              ? AppColors.primary.withAlpha(100)
              : const Color(0xFF30363D),
        ),
      ),
      child: Row(
        children: [
          Text(
            unreadCount > 0 ? '🔔' : '✅',
            style: const TextStyle(fontSize: 42),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tus avisos',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  unreadCount > 0
                      ? '$unreadCount sin leer · $totalCount en total'
                      : 'Todo leído · $totalCount en total',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotificationModel notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  String get _icon {
    switch (notification.type) {
      case 'results_available':
        return '📊';
      case 'challenge_received':
        return '⚔️';
      case 'challenge_result':
        return '🎯';
      case 'friend_request':
        return '👋';
      case 'friend_accepted':
        return '👥';
      case 'achievement_unlocked':
        return '🏆';
      case 'league_up':
        return '💎';
      case 'streak_warning':
        return '🔥';
      default:
        return '🔔';
    }
  }

  Color get _accentColor {
    if (notification.read) {
      return const Color(0xFF30363D);
    }

    switch (notification.type) {
      case 'achievement_unlocked':
      case 'league_up':
        return AppColors.gold;
      case 'challenge_received':
      case 'streak_warning':
        return Colors.orangeAccent;
      default:
        return AppColors.primary;
    }
  }

  String get _timeText {
    final createdAt = notification.createdAt;

    if (createdAt == null) {
      return 'Ahora';
    }

    final difference = DateTime.now().difference(createdAt);

    if (difference.inMinutes < 1) return 'Ahora';
    if (difference.inMinutes < 60) return 'Hace ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'Hace ${difference.inHours} h';
    if (difference.inDays == 1) return 'Ayer';
    if (difference.inDays < 7) return 'Hace ${difference.inDays} días';

    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _accentColor.withAlpha(notification.read ? 70 : 130),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: _accentColor.withAlpha(notification.read ? 18 : 35),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  _icon,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!notification.read) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                      ],
                      Expanded(
                        child: Text(
                          notification.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: notification.read
                                ? FontWeight.w600
                                : FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notification.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _timeText,
                    style: TextStyle(
                      color: _accentColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}