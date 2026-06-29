import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';
import 'animated_game_button.dart';

enum AppTileType {
  normal,
  highlighted,
  reward,
  warning,
}

class AppTile extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final AppTileType type;

  const AppTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.type = AppTileType.normal,
  });

  Color get _accentColor {
    switch (type) {
      case AppTileType.highlighted:
        return AppColors.primary;
      case AppTileType.reward:
        return AppColors.gold;
      case AppTileType.warning:
        return Colors.orangeAccent;
      case AppTileType.normal:
        return const Color(0xFF30363D);
    }
  }

  Color get _borderColor {
    if (type == AppTileType.normal) {
      return const Color(0xFF30363D);
    }

    return _accentColor.withAlpha(110);
  }

  Color get _shadowColor {
    if (type == AppTileType.normal) {
      return Colors.transparent;
    }

    return _accentColor.withAlpha(28);
  }

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: _accentColor.withAlpha(35),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                icon,
                style: const TextStyle(fontSize: 30),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing ??
              Icon(
                onTap == null ? Icons.lock_outline : Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
        ],
      ),
    );

    if (onTap == null) {
      return Opacity(
        opacity: 0.75,
        child: tile,
      );
    }

    return AnimatedGameButton(
      onTap: () async {
        await AppSoundService.playTap();
        onTap?.call();
      },
      child: tile,
    );
  }
}