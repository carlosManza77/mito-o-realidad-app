import 'package:flutter/material.dart';

import '../sounds/app_sound_service.dart';
import '../theme/app_colors.dart';
import 'animated_character.dart';
import 'animated_game_button.dart';

enum AppCharacter {
  mythos,
  nova,
}

enum AppCharacterExpression {
  happy,
  laugh,
  thinking,
  celebrate,
}

class CharacterMessageCard extends StatelessWidget {
  final AppCharacter character;
  final AppCharacterExpression expression;
  final String message;
  final String? title;
  final VoidCallback? onTap;

  const CharacterMessageCard({
    super.key,
    required this.character,
    required this.message,
    this.expression = AppCharacterExpression.happy,
    this.title,
    this.onTap,
  });

  String get _name {
    switch (character) {
      case AppCharacter.mythos:
        return 'Mythos';
      case AppCharacter.nova:
        return 'Nova';
    }
  }

  String get _asset {
    if (character == AppCharacter.mythos) {
      switch (expression) {
        case AppCharacterExpression.laugh:
          return 'assets/characters/mythos_laugh.png';
        case AppCharacterExpression.thinking:
          return 'assets/characters/mythos_surprised.png';
        case AppCharacterExpression.celebrate:
        case AppCharacterExpression.happy:
          return 'assets/characters/mythos_happy.png';
      }
    }

    switch (expression) {
      case AppCharacterExpression.celebrate:
        return 'assets/characters/nova_celebrate.png';
      case AppCharacterExpression.thinking:
        return 'assets/characters/nova_thinking.png';
      case AppCharacterExpression.laugh:
      case AppCharacterExpression.happy:
        return 'assets/characters/nova_happy.png';
    }
  }

  Color get _accentColor {
    switch (character) {
      case AppCharacter.mythos:
        return const Color(0xFF9B5CFF);
      case AppCharacter.nova:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _accentColor.withAlpha(90),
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
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: _accentColor.withAlpha(35),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: AnimatedCharacter(
                asset: _asset,
                size: 64,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title ?? _name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return content;
    }

    return AnimatedGameButton(
      onTap: () async {
        await AppSoundService.playTap();
        onTap?.call();
      },
      child: content,
    );
  }
}