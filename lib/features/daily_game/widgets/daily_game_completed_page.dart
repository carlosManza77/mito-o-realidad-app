import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_stat_card.dart';
import '../../../core/widgets/character_message_card.dart';

class DailyGameCompletedPage extends StatelessWidget {
  final int totalAnswers;
  final int streak;

  const DailyGameCompletedPage({
    super.key,
    required this.totalAnswers,
    required this.streak,
  });

  bool get _hasStreakChest =>
      streak == 3 || streak == 7 || streak == 14 || streak == 30;

  String get _chestTitle {
    switch (streak) {
      case 30:
        return '🏆 Cofre legendario desbloqueado';
      case 14:
        return '💜 Cofre épico desbloqueado';
      case 7:
        return '✨ Cofre especial desbloqueado';
      default:
        return '🎁 Cofre de racha desbloqueado';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 28),

            const Text(
              '🎉',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 90),
            ),

            const SizedBox(height: 18),

            const Text(
              '¡Misión completada!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w900,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Has respondido las $totalAnswers preguntas de hoy.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 17,
                height: 1.45,
              ),
            ),

            const SizedBox(height: 28),

            AppStatCard(
              icon: '🔥',
              value: '$streak',
              label: streak == 1 ? 'día seguido' : 'días seguidos',
              type: streak >= 7
                  ? AppStatCardType.reward
                  : AppStatCardType.highlighted,
            ),

            const SizedBox(height: 22),

            const CharacterMessageCard(
              character: AppCharacter.nova,
              expression: AppCharacterExpression.celebrate,
              title: 'Nova',
              message:
              '¡Buen trabajo! Mañana descubrirás si acertaste y cómo respondió toda la comunidad.',
            ),

            if (_hasStreakChest) ...[
              const SizedBox(height: 20),
              AppCard(
                type: AppCardType.reward,
                showShadow: true,
                child: Column(
                  children: [
                    const Text(
                      '🎁',
                      style: TextStyle(fontSize: 58),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _chestTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Muy pronto estos cofres contendrán monedas, avatares exclusivos y recompensas especiales.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            AppCard(
              type: AppCardType.highlighted,
              child: const Column(
                children: [
                  Text(
                    '⏳ ¿Qué ocurre ahora?',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Mañana conocerás la respuesta correcta, los puntos obtenidos y si pensabas igual que la mayoría de jugadores.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            AppButton(
              text: 'VOLVER AL INICIO',
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}