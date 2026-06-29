import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';
import 'animated_game_button.dart';

class AppScreen extends StatelessWidget {
  final String title;
  final Widget child;
  final bool showBackButton;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  final bool resizeToAvoidBottomInset;

  const AppScreen({
    super.key,
    required this.title,
    required this.child,
    this.showBackButton = true,
    this.action,
    this.padding = EdgeInsets.zero,
    this.resizeToAvoidBottomInset = true,
  });

  Future<void> _goBack(BuildContext context) async {
    await AppSoundService.playTap();

    if (context.mounted) {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shouldShowBack = showBackButton && Navigator.canPop(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: shouldShowBack
                        ? AnimatedGameButton(
                      onTap: () => _goBack(context),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.textPrimary,
                        size: 22,
                      ),
                    )
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: action,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: padding,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}