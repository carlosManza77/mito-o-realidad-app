import 'dart:async';

import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';
import 'animated_game_button.dart';

enum AppButtonType {
  primary,
  secondary,
  outline,
  danger,
  reward,
}

class AppButton extends StatelessWidget {
  final String text;
  final FutureOr<void> Function()? onTap;
  final AppButtonType type;
  final IconData? icon;
  final bool isLoading;
  final bool enabled;
  final double height;
  final bool playSound;

  const AppButton({
    super.key,
    required this.text,
    required this.onTap,
    this.type = AppButtonType.primary,
    this.icon,
    this.isLoading = false,
    this.enabled = true,
    this.height = 56,
    this.playSound = true,
  });

  bool get _disabled => !enabled || isLoading || onTap == null;

  Color get _backgroundColor {
    if (_disabled) {
      return const Color(0xFF30363D);
    }

    switch (type) {
      case AppButtonType.primary:
        return AppColors.primary;
      case AppButtonType.secondary:
        return const Color(0xFF30363D);
      case AppButtonType.outline:
        return Colors.transparent;
      case AppButtonType.danger:
        return Colors.redAccent;
      case AppButtonType.reward:
        return AppColors.gold;
    }
  }

  Color get _foregroundColor {
    if (_disabled) {
      return AppColors.textSecondary;
    }

    switch (type) {
      case AppButtonType.outline:
        return AppColors.primary;
      case AppButtonType.reward:
        return Colors.black;
      case AppButtonType.primary:
      case AppButtonType.secondary:
      case AppButtonType.danger:
        return Colors.white;
    }
  }

  Color get _borderColor {
    if (_disabled) {
      return Colors.transparent;
    }

    switch (type) {
      case AppButtonType.outline:
        return AppColors.primary.withAlpha(130);
      case AppButtonType.reward:
        return AppColors.gold.withAlpha(160);
      case AppButtonType.primary:
      case AppButtonType.secondary:
      case AppButtonType.danger:
        return Colors.transparent;
    }
  }

  Future<void> _handleTap() async {
    if (_disabled) {
      return;
    }

    if (playSound) {
      await AppSoundService.playTap();
    }

    await onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedGameButton(
      enabled: !_disabled,
      onTap: _handleTap,
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: _backgroundColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _borderColor,
            width: type == AppButtonType.outline ? 1.5 : 1,
          ),
          boxShadow: _disabled
              ? null
              : [
            BoxShadow(
              color: _backgroundColor.withAlpha(55),
              blurRadius: 14,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: _foregroundColor,
            ),
          )
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: _foregroundColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _foregroundColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}