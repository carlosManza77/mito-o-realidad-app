import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_card.dart';

enum AppStatCardType {
  normal,
  highlighted,
  reward,
  warning,
}

class AppStatCard extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  final AppStatCardType type;
  final VoidCallback? onTap;

  const AppStatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.type = AppStatCardType.normal,
    this.onTap,
  });

  AppCardType get _cardType {
    switch (type) {
      case AppStatCardType.highlighted:
        return AppCardType.highlighted;
      case AppStatCardType.reward:
        return AppCardType.reward;
      case AppStatCardType.warning:
        return AppCardType.warning;
      case AppStatCardType.normal:
        return AppCardType.normal;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: _cardType,
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 10,
      ),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 27),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}