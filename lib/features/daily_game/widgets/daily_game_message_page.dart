import 'package:flutter/material.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_screen.dart';
import '../../../core/widgets/character_message_card.dart';

class DailyGameMessagePage extends StatelessWidget {
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback onButtonTap;
  final AppCharacter character;
  final AppCharacterExpression expression;

  const DailyGameMessagePage({
    super.key,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.onButtonTap,
    this.character = AppCharacter.nova,
    this.expression = AppCharacterExpression.happy,
  });

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: '',
      showBackButton: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Column(
          children: [
            const Spacer(),

            CharacterMessageCard(
              character: character,
              expression: expression,
              title: title,
              message: message,
            ),

            const SizedBox(height: 40),

            AppButton(
              text: buttonText,
              onTap: onButtonTap,
            ),

            const Spacer(),
          ],
        ),
      ),
    );
  }
}