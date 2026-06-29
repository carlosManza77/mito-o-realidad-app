import 'package:flutter/material.dart';

import '../../../core/sounds/app_sound_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/animated_game_button.dart';

class NotificationBell extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const NotificationBell({
    super.key,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasNotifications = count > 0;

    return AnimatedGameButton(
      onTap: () async {
        await AppSoundService.playTap();
        onTap();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: hasNotifications
                    ? AppColors.primary.withAlpha(120)
                    : const Color(0xFF30363D),
              ),
            ),
            child: Icon(
              hasNotifications
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color:
              hasNotifications ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          if (hasNotifications)
            Positioned(
              right: -2,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count > 9 ? '9+' : '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}