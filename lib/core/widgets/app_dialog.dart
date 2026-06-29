import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';
import 'animated_game_button.dart';

enum AppDialogType {
  success,
  reward,
  warning,
  error,
  info,
}

class AppDialog extends StatefulWidget {
  final String title;
  final String message;
  final String icon;
  final String primaryButtonText;
  final VoidCallback? onPrimaryPressed;
  final Widget? extraContent;
  final AppDialogType type;
  final bool playSound;

  const AppDialog({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    this.primaryButtonText = 'GENIAL',
    this.onPrimaryPressed,
    this.extraContent,
    this.type = AppDialogType.info,
    this.playSound = true,
  });

  @override
  State<AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<AppDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  Color get _accentColor {
    switch (widget.type) {
      case AppDialogType.success:
        return AppColors.primary;
      case AppDialogType.reward:
        return AppColors.gold;
      case AppDialogType.warning:
        return Colors.orangeAccent;
      case AppDialogType.error:
        return Colors.redAccent;
      case AppDialogType.info:
        return AppColors.primary;
    }
  }

  @override
  void initState() {
    super.initState();

    if (widget.playSound) {
      switch (widget.type) {
        case AppDialogType.success:
          AppSoundService.playSuccess();
          break;
        case AppDialogType.reward:
          AppSoundService.playReward();
          break;
        case AppDialogType.error:
          AppSoundService.playError();
          break;
        case AppDialogType.warning:
        case AppDialogType.info:
          AppSoundService.playTap();
          break;
      }
    }

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    widget.onPrimaryPressed?.call();

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AlertDialog(
          backgroundColor: const Color(0xFF161B22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          content: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 360,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: _accentColor.withAlpha(35),
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(
                      color: _accentColor.withAlpha(120),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      widget.icon,
                      style: const TextStyle(fontSize: 62),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                if (widget.extraContent != null) ...[
                  const SizedBox(height: 18),
                  widget.extraContent!,
                ],
                const SizedBox(height: 24),
                AnimatedGameButton(
                  onTap: _close,
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _accentColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: Text(
                        widget.primaryButtonText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}