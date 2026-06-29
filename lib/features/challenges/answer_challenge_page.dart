import 'package:flutter/material.dart';

import '../../core/sounds/app_sound_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_screen.dart';
import '../achievements/achievement_service.dart';
import '../achievements/widgets/achievement_unlocked_dialog.dart';
import 'challenge_service.dart';
import 'models/challenge_model.dart';

class AnswerChallengePage extends StatefulWidget {
  final ChallengeModel challenge;

  const AnswerChallengePage({
    super.key,
    required this.challenge,
  });

  @override
  State<AnswerChallengePage> createState() => _AnswerChallengePageState();
}

class _AnswerChallengePageState extends State<AnswerChallengePage> {
  static const ChallengeService _challengeService = ChallengeService();
  static const AchievementService _achievementService = AchievementService();

  bool _isSaving = false;
  bool? _selectedAnswer;

  Future<void> _answerChallenge() async {
    final selectedAnswer = _selectedAnswer;

    if (selectedAnswer == null || _isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final result = await _challengeService.answerChallenge(
        challenge: widget.challenge,
        receiverAnswer: selectedAnswer,
      );

      if (result.wasCorrect) {
        await AppSoundService.playSuccess();
      } else {
        await AppSoundService.playError();
      }

      if (!mounted) {
        return;
      }

      await _showChallengeResultDialog(result.wasCorrect);

      final unlockedAchievements =
      await _achievementService.checkAndUnlockAchievements(
        userId: result.winnerUserId,
      );

      if (!mounted) {
        return;
      }

      if (unlockedAchievements.isNotEmpty) {
        await AppSoundService.playAchievement();

        if (!mounted) {
          return;
        }

        await showDialog(
          context: context,
          builder: (_) => AchievementUnlockedDialog(
            achievements: unlockedAchievements,
          ),
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo responder el desafío.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showChallengeResultDialog(bool wasCorrect) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Text(
          wasCorrect ? '¡Tocado y hundido! 🎯' : '¡Te la ha colado! 😅',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              wasCorrect ? '✅' : '❌',
              style: const TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 12),
            Text(
              wasCorrect
                  ? 'Has acertado el desafío y ganas ${widget.challenge.points} puntos.'
                  : 'Has fallado. ${widget.challenge.fromUsername} gana ${widget.challenge.points} puntos.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Respuesta correcta: ${widget.challenge.correctAnswer ? 'REALIDAD' : 'MITO'}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.challenge.explanation,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'CONTINUAR',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Desafío',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '${widget.challenge.fromUsername} te ha retado ⚔️',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Si aciertas, ganas ${widget.challenge.points} puntos. Si fallas, los gana ${widget.challenge.fromUsername}.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: AppColors.primary.withAlpha(90),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.challenge.category,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.challenge.question,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Dificultad: ${widget.challenge.difficulty}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _AnswerOption(
            title: 'MITO',
            selected: _selectedAnswer == false,
            onTap: () {
              setState(() {
                _selectedAnswer = false;
              });
            },
          ),
          const SizedBox(height: 12),
          _AnswerOption(
            title: 'REALIDAD',
            selected: _selectedAnswer == true,
            onTap: () {
              setState(() {
                _selectedAnswer = true;
              });
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 58,
            child: ElevatedButton(
              onPressed:
              _selectedAnswer == null || _isSaving ? null : _answerChallenge,
              child: _isSaving
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'RESPONDER DESAFÍO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerOption extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _AnswerOption({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFF30363D),
          ),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}