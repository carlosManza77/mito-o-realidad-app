import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_progress_bar.dart';
import '../../core/widgets/app_screen.dart';
import 'daily_results_processor.dart';
import 'models/results_data.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  static const DailyResultsProcessor _resultsProcessor =
  DailyResultsProcessor();

  Future<ResultsData> _loadResults() {
    return _resultsProcessor.processYesterdayResults();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ResultsData>(
      future: _loadResults(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppScreen(
            title: 'Resultados',
            child: AppLoading(
              message: 'Nova está calculando tus resultados...',
            ),
          );
        }

        if (snapshot.hasError) {
          return const AppScreen(
            title: 'Resultados',
            child: AppEmptyState(
              icon: '⚠️',
              title: 'No se pudieron cargar los resultados',
              message: 'Inténtalo de nuevo más tarde.',
            ),
          );
        }

        final data = snapshot.data!;

        if (data.results.isEmpty) {
          return AppScreen(
            title: 'Resultados',
            child: AppEmptyState(
              icon: '🕒',
              title: 'Aún no hay resultados',
              message:
              'No encontramos una partida completada para el día ${data.date}. Juega hoy y vuelve mañana para ver tus resultados.',
            ),
          );
        }

        return AppScreen(
          title: 'Resultados',
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _ResultsHeader(data: data),
              const SizedBox(height: 20),
              _SummaryCard(data: data),
              const SizedBox(height: 24),
              const Text(
                'Tus respuestas',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...data.results.map(
                    (result) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _ResultCard(result: result),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  final ResultsData data;

  const _ResultsHeader({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${data.emoji} ${data.headline}',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 32,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Resultados reales del día ${data.date}.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final ResultsData data;

  const _SummaryCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type:
      data.successRate >= 0.66 ? AppCardType.reward : AppCardType.highlighted,
      showShadow: true,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Text(
            data.emoji,
            style: const TextStyle(fontSize: 54),
          ),
          const SizedBox(height: 10),
          Text(
            '${data.correctAnswers}/${data.totalQuestions}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 46,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'aciertos',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 18),
          AppProgressBar(
            value: data.successRate,
            height: 14,
            color: data.successRate >= 0.66 ? AppColors.gold : AppColors.primary,
            showGlow: true,
          ),
          const SizedBox(height: 18),
          Text(
            '+${data.totalPoints} puntos',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (data.unlockedAchievementsCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              data.unlockedAchievementsCount == 1
                  ? '🏆 1 logro desbloqueado'
                  : '🏆 ${data.unlockedAchievementsCount} logros desbloqueados',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final ResultItem result;

  const _ResultCard({
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: result.isCorrect ? AppCardType.reward : AppCardType.normal,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${result.isCorrect ? '✅' : '❌'} ${result.question}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 16),
          _AnswerRow(
            label: 'Tu respuesta',
            value: result.userAnswerText,
          ),
          const SizedBox(height: 8),
          _AnswerRow(
            label: 'Respuesta correcta',
            value: result.correctAnswerText,
          ),
          const SizedBox(height: 14),
          Text(
            result.explanation,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _SmallBadge(text: result.categoryName),
              const SizedBox(width: 8),
              _SmallBadge(text: result.difficulty),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            result.points > 0 ? '+${result.points} puntos' : '0 puntos',
            style: TextStyle(
              color:
              result.points > 0 ? AppColors.gold : AppColors.textSecondary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final String text;

  const _SmallBadge({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(28),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  final String label;
  final String value;

  const _AnswerRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label:',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}