import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color color;
  final Color backgroundColor;
  final Duration duration;
  final bool showGlow;
  final bool showPercentage;

  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 12,
    this.color = AppColors.primary,
    this.backgroundColor = const Color(0xFF30363D),
    this.duration = const Duration(milliseconds: 650),
    this.showGlow = true,
    this.showPercentage = false,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = value.clamp(0.0, 1.0).toDouble();
    final percentage = (safeValue * 100).round();

    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        color: backgroundColor,
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: duration,
            curve: Curves.easeOutCubic,
            widthFactor: safeValue,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
                boxShadow: showGlow
                    ? [
                  BoxShadow(
                    color: color.withAlpha(95),
                    blurRadius: 12,
                  ),
                ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );

    if (!showPercentage) {
      return bar;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        bar,
        const SizedBox(height: 6),
        Text(
          '$percentage%',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}