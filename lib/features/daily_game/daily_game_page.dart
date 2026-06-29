import 'package:flutter/material.dart';

import '../../core/sounds/app_sound_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_snack_bar.dart';
import 'daily_game_service.dart';
import 'daily_question_card.dart';
import 'models/question_model.dart';
import 'models/user_answer_model.dart';
import 'widgets/daily_game_completed_page.dart';
import 'widgets/daily_game_message_page.dart';

class DailyGamePage extends StatefulWidget {
  const DailyGamePage({super.key});

  @override
  State<DailyGamePage> createState() => _DailyGamePageState();
}

class _DailyGamePageState extends State<DailyGamePage> {
  static const DailyGameService _dailyGameService = DailyGameService();

  late Future<DailyGameLoadResult> _dailyGameFuture;

  int _currentQuestionIndex = 0;
  bool _isSaving = false;

  final List<UserAnswerModel> _userAnswers = [];

  @override
  void initState() {
    super.initState();
    _dailyGameFuture = _dailyGameService.loadTodayGame();
  }

  Future<void> _answerQuestion(
      bool answer,
      List<QuestionModel> questions,
      ) async {
    if (_isSaving || _currentQuestionIndex >= questions.length) {
      return;
    }

    final currentQuestion = questions[_currentQuestionIndex];

    _userAnswers.add(
      UserAnswerModel(
        questionId: currentQuestion.id,
        answer: answer,
      ),
    );

    if (_currentQuestionIndex < questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
      return;
    }

    await _saveDailyGameResult();
  }

  Future<void> _saveDailyGameResult() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final result = await _dailyGameService.submitTodayGame(
        answers: List<UserAnswerModel>.unmodifiable(_userAnswers),
      );

      if (!mounted) {
        return;
      }

      if (result.alreadyPlayed) {
        AppSnackBar.show(
          context,
          title: 'Ya habías jugado hoy',
          message: 'Tus respuestas ya estaban guardadas.',
          type: AppSnackBarType.info,
        );

        Navigator.pop(context);
        return;
      }

      await AppSoundService.playReward();

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DailyGameCompletedPage(
            totalAnswers: _userAnswers.length,
            streak: result.streak,
          ),
        ),
      );
    } catch (e) {
      debugPrint('SAVE DAILY GAME ERROR: $e');

      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
      });

      AppSnackBar.show(
        context,
        title: 'No se guardaron tus respuestas',
        message: 'Revisa tu conexión e inténtalo de nuevo.',
        type: AppSnackBarType.error,
      );
    }
  }

  void _goHome() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DailyGameLoadResult>(
      future: _dailyGameFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: AppLoading(
                message: 'Nova está preparando el reto de hoy...',
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return DailyGameMessagePage(
            title: 'Aún no hay preguntas',
            message:
            'Las preguntas de hoy todavía no están disponibles. Vuelve más tarde.',
            buttonText: 'VOLVER AL INICIO',
            onButtonTap: _goHome,
          );
        }

        final state = snapshot.data!;

        if (state.alreadyPlayed) {
          return DailyGameMessagePage(
            title: 'Ya has jugado hoy',
            message:
            'Tus respuestas ya están guardadas. Vuelve mañana para descubrir si tú y la comunidad teníais razón.',
            buttonText: 'VOLVER AL INICIO',
            onButtonTap: _goHome,
          );
        }

        final questions = state.questions;

        if (questions.isEmpty) {
          return DailyGameMessagePage(
            title: 'Aún no hay preguntas',
            message:
            'Las preguntas de hoy todavía no están disponibles. Vuelve más tarde.',
            buttonText: 'VOLVER AL INICIO',
            onButtonTap: _goHome,
          );
        }

        final questionNumber = _currentQuestionIndex + 1;
        final totalQuestions = questions.length;
        final currentQuestion = questions[_currentQuestionIndex];

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _isSaving
                  ? const AppLoading(
                message: 'Guardando tus respuestas...',
              )
                  : DailyQuestionCard(
                question: currentQuestion,
                questionNumber: questionNumber,
                totalQuestions: totalQuestions,
                onMythTap: () => _answerQuestion(false, questions),
                onRealityTap: () => _answerQuestion(true, questions),
              ),
            ),
          ),
        );
      },
    );
  }
}