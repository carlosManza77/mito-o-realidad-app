import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';

enum AppSnackBarType {
  success,
  info,
  warning,
  error,
  reward,
}

class AppSnackBar {
  AppSnackBar._();

  static void show(
      BuildContext context, {
        required String title,
        required String message,
        AppSnackBarType type = AppSnackBarType.info,
        Duration duration = const Duration(seconds: 3),
        bool playSound = true,
      }) {
    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          content: _AppSnackBarContent(
            title: title,
            message: message,
            type: type,
            playSound: playSound,
          ),
        ),
      );
  }
}

class _AppSnackBarContent extends StatefulWidget {
  final String title;
  final String message;
  final AppSnackBarType type;
  final bool playSound;

  const _AppSnackBarContent({
    required this.title,
    required this.message,
    required this.type,
    required this.playSound,
  });

  @override
  State<_AppSnackBarContent> createState() => _AppSnackBarContentState();
}

class _AppSnackBarContentState extends State<_AppSnackBarContent> {
  String get _icon {
    switch (widget.type) {
      case AppSnackBarType.success:
        return '✅';
      case AppSnackBarType.warning:
        return '⚠️';
      case AppSnackBarType.error:
        return '❌';
      case AppSnackBarType.reward:
        return '🏆';
      case AppSnackBarType.info:
        return 'ℹ️';
    }
  }

  Color get _accentColor {
    switch (widget.type) {
      case AppSnackBarType.success:
        return AppColors.primary;
      case AppSnackBarType.warning:
        return Colors.orangeAccent;
      case AppSnackBarType.error:
        return Colors.redAccent;
      case AppSnackBarType.reward:
        return AppColors.gold;
      case AppSnackBarType.info:
        return AppColors.primary;
    }
  }

  @override
  void initState() {
    super.initState();

    if (!widget.playSound) {
      return;
    }

    switch (widget.type) {
      case AppSnackBarType.success:
        AppSoundService.playSuccess();
        break;
      case AppSnackBarType.error:
        AppSoundService.playError();
        break;
      case AppSnackBarType.reward:
        AppSoundService.playReward();
        break;
      case AppSnackBarType.warning:
      case AppSnackBarType.info:
        AppSoundService.playTap();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _accentColor.withAlpha(100),
          ),
          boxShadow: [
            BoxShadow(
              color: _accentColor.withAlpha(28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(
              _icon,
              style: const TextStyle(fontSize: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _accentColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}