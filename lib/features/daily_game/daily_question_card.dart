import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_progress_bar.dart';
import 'models/question_model.dart';

class DailyQuestionCard extends StatelessWidget {
  final QuestionModel question;
  final int questionNumber;
  final int totalQuestions;
  final Future<void> Function() onMythTap;
  final Future<void> Function() onRealityTap;

  const DailyQuestionCard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.totalQuestions,
    required this.onMythTap,
    required this.onRealityTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalQuestions == 0 ? 0.0 : questionNumber / totalQuestions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _QuestionHeader(
          questionNumber: questionNumber,
          totalQuestions: totalQuestions,
          progress: progress,
        ),
        const Spacer(),
        AppCard(
          type: AppCardType.highlighted,
          showShadow: true,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                question.category,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                question.question,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        AppButton(
          text: 'MITO',
          type: AppButtonType.outline,
          onTap: onMythTap,
        ),
        const SizedBox(height: 16),
        AppButton(
          text: 'REALIDAD',
          type: AppButtonType.primary,
          onTap: onRealityTap,
        ),
        const Spacer(),
        const Center(
          child: Text(
            'No verás la respuesta correcta hasta mañana.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuestionHeader extends StatelessWidget {
  final int questionNumber;
  final int totalQuestions;
  final double progress;

  const _QuestionHeader({
    required this.questionNumber,
    required this.totalQuestions,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pregunta $questionNumber de $totalQuestions',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        AppProgressBar(
          value: progress,
          height: 13,
          showGlow: true,
        ),
      ],
    );
  }
}