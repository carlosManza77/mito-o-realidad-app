import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'animated_game_button.dart';

enum AppConfirmDialogType {
  normal,
  danger,
  reward,
}

class AppConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String icon;
  final String confirmText;
  final String cancelText;
  final AppConfirmDialogType type;

  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.icon = '❓',
    this.confirmText = 'Confirmar',
    this.cancelText = 'Cancelar',
    this.type = AppConfirmDialogType.normal,
  });

  Color get _accentColor {
    switch (type) {
      case AppConfirmDialogType.danger:
        return Colors.redAccent;
      case AppConfirmDialogType.reward:
        return AppColors.gold;
      case AppConfirmDialogType.normal:
        return AppColors.primary;
    }
  }

  static Future<bool> show(
      BuildContext context, {
        required String title,
        required String message,
        String icon = '❓',
        String confirmText = 'Confirmar',
        String cancelText = 'Cancelar',
        AppConfirmDialogType type = AppConfirmDialogType.normal,
      }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: title,
        message: message,
        icon: icon,
        confirmText: confirmText,
        cancelText: cancelText,
        type: type,
      ),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF161B22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 58),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: AnimatedGameButton(
                  onTap: () => Navigator.pop(context, false),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFF30363D),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        cancelText,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedGameButton(
                  onTap: () => Navigator.pop(context, true),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: _accentColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        confirmText,
                        style: TextStyle(
                          color: type == AppConfirmDialogType.reward
                              ? Colors.black
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}