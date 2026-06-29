import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'animated_character.dart';

enum AppLoadingCharacter {
  none,
  nova,
  mythos,
}

class AppLoading extends StatefulWidget {
  final String message;
  final AppLoadingCharacter character;

  const AppLoading({
    super.key,
    this.message = 'Cargando...',
    this.character = AppLoadingCharacter.nova,
  });

  @override
  State<AppLoading> createState() => _AppLoadingState();
}

class _AppLoadingState extends State<AppLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  String get _asset {
    switch (widget.character) {
      case AppLoadingCharacter.mythos:
        return 'assets/characters/mythos_happy.png';
      case AppLoadingCharacter.nova:
        return 'assets/characters/nova_happy.png';
      case AppLoadingCharacter.none:
        return '';
    }
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showCharacter = widget.character != AppLoadingCharacter.none;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showCharacter) ...[
              AnimatedCharacter(
                asset: _asset,
                size: 92,
              ),
              const SizedBox(height: 20),
            ],
            ScaleTransition(
              scale: Tween<double>(
                begin: 0.92,
                end: 1.08,
              ).animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: Curves.easeInOut,
                ),
              ),
              child: const CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}