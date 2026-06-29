import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';
import 'animated_game_button.dart';

enum AppCardType {
  normal,
  highlighted,
  reward,
  warning,
  error,
}

class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final AppCardType type;
  final bool showShadow;
  final bool playSound;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.type = AppCardType.normal,
    this.showShadow = false,
    this.playSound = true,
  });

  Color get _accentColor {
    switch (type) {
      case AppCardType.highlighted:
        return AppColors.primary;
      case AppCardType.reward:
        return AppColors.gold;
      case AppCardType.warning:
        return Colors.orangeAccent;
      case AppCardType.error:
        return Colors.redAccent;
      case AppCardType.normal:
        return const Color(0xFF30363D);
    }
  }

  Color get _borderColor {
    if (type == AppCardType.normal) {
      return const Color(0xFF30363D);
    }

    return _accentColor.withAlpha(100);
  }

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderColor),
        boxShadow: showShadow
            ? [
          BoxShadow(
            color: _accentColor.withAlpha(28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ]
            : null,
      ),
      child: child,
    );

    if (onTap == null) {
      return card;
    }

    return AnimatedGameButton(
      onTap: () async {
        if (playSound) {
          await AppSoundService.playTap();
        }

        onTap?.call();
      },
      child: card,
    );
  }
}