import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/game_day/game_day_service.dart';
import '../../core/theme/app_colors.dart';
import 'models/daily_game_result_model.dart';
import 'models/question_model.dart';
import 'models/user_answer_model.dart';

class DailyGamePage extends StatefulWidget {
  const DailyGamePage({super.key});

  @override
  State<DailyGamePage> createState() => _DailyGamePageState();
}

class _DailyGamePageState extends State<DailyGamePage> {
  final GameDayService _gameDayService = const GameDayService();

  int currentQuestionIndex = 0;
  bool isSaving = false;

  final List<UserAnswerModel> userAnswers = [];

  Future<_DailyGameStateData> _loadDailyGameState() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      throw Exception('No hay usuario autenticado.');
    }

    final currentGameDay = _gameDayService.getCurrentGameDay();

    final answerDocument = await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .collection('daily_answers')
        .doc(currentGameDay)
        .get();

    if (answerDocument.exists) {
      return const _DailyGameStateData(
        alreadyPlayed: true,
        questions: [],
      );
    }

    final questionsDocument = await FirebaseFirestore.instance
        .collection('daily_questions')
        .doc(currentGameDay)
        .get();

    if (!questionsDocument.exists) {
      throw Exception('No hay preguntas para hoy.');
    }

    final data = questionsDocument.data();

    if (data == null || data['questions'] == null) {
      throw Exception('El documento de preguntas está vacío.');
    }

    final rawQuestions = data['questions'] as List<dynamic>;

    final questions = rawQuestions
        .map(
          (item) => QuestionModel.fromMap(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();

    return _DailyGameStateData(
      alreadyPlayed: false,
      questions: questions,
    );
  }

  Future<void> _answerQuestion(
      bool answer,
      List<QuestionModel> questions,
      ) async {
    if (isSaving) return;

    final currentQuestion = questions[currentQuestionIndex];

    userAnswers.add(
      UserAnswerModel(
        questionId: currentQuestion.id,
        answer: answer,
      ),
    );

    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
      });
      return;
    }

    await _saveDailyGameResult();
  }

  Future<void> _saveDailyGameResult() async {
    setState(() {
      isSaving = true;
    });

    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        throw Exception('No hay usuario autenticado.');
      }

      final currentGameDay = _gameDayService.getCurrentGameDay();

      final result = DailyGameResultModel(
        userId: firebaseUser.uid,
        date: currentGameDay,
        completed: true,
        pointsProcessed: false,
        answers: userAnswers,
        completedAt: DateTime.now(),
      );

      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid);

      final answerRef =
      userRef.collection('daily_answers').doc(currentGameDay);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final userSnapshot = await transaction.get(userRef);
        final userData = userSnapshot.data();

        final currentStreak = userData?['streak'] ?? 0;
        final currentBestStreak = userData?['bestStreak'] ?? 0;
        final lastPlayedGameDay = userData?['lastPlayedGameDay'];

        int newStreak = 1;

        if (lastPlayedGameDay is String &&
            lastPlayedGameDay.isNotEmpty) {
          if (_gameDayService.isConsecutiveGameDay(
            previousGameDay: lastPlayedGameDay,
            currentGameDay: currentGameDay,
          )) {
            newStreak = currentStreak + 1;
          } else if (lastPlayedGameDay == currentGameDay) {
            newStreak = currentStreak;
          } else {
            newStreak = 1;
          }
        }

        final newBestStreak = newStreak > currentBestStreak
            ? newStreak
            : currentBestStreak;

        transaction.set(answerRef, result.toFirestore());

        transaction.update(userRef, {
          'streak': newStreak,
          'bestStreak': newBestStreak,
          'lastPlayedGameDay': currentGameDay,
          'gamesPlayed': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DailyGameCompletedPage(
            totalAnswers: userAnswers.length,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudieron guardar tus respuestas. Inténtalo de nuevo.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DailyGameStateData>(
      future: _loadDailyGameState(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const _DailyGameMessagePage(
            icon: '🕒',
            title: 'Aún no hay preguntas',
            message:
            'Las preguntas de hoy todavía no están disponibles. Vuelve más tarde.',
            buttonText: 'VOLVER AL INICIO',
          );
        }

        final state = snapshot.data!;

        if (state.alreadyPlayed) {
          return const _DailyGameMessagePage(
            icon: '✅',
            title: 'Ya has jugado hoy',
            message:
            'Tus respuestas ya están guardadas. Vuelve mañana para descubrir si tú y la comunidad teníais razón.',
            buttonText: 'VOLVER AL INICIO',
          );
        }

        final questions = state.questions;

        if (questions.isEmpty) {
          return const _DailyGameMessagePage(
            icon: '🕒',
            title: 'Aún no hay preguntas',
            message:
            'Las preguntas de hoy todavía no están disponibles. Vuelve más tarde.',
            buttonText: 'VOLVER AL INICIO',
          );
        }

        final questionNumber = currentQuestionIndex + 1;
        final totalQuestions = questions.length;
        final currentQuestion = questions[currentQuestionIndex];

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: isSaving
                  ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Guardando tus respuestas...',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
                  : Column(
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
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: questionNumber / totalQuestions,
                    backgroundColor: const Color(0xFF30363D),
                    color: AppColors.primary,
                  ),
                  const Spacer(),
                  Text(
                    currentQuestion.question,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: OutlinedButton(
                      onPressed: () =>
                          _answerQuestion(false, questions),
                      child: const Text(
                        'MITO',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: () =>
                          _answerQuestion(true, questions),
                      child: const Text(
                        'REALIDAD',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'No verás la respuesta correcta hasta mañana.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DailyGameStateData {
  final bool alreadyPlayed;
  final List<QuestionModel> questions;

  const _DailyGameStateData({
    required this.alreadyPlayed,
    required this.questions,
  });
}

class _DailyGameMessagePage extends StatelessWidget {
  final String icon;
  final String title;
  final String message;
  final String buttonText;

  const _DailyGameMessagePage({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonText,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(
                icon,
                style: const TextStyle(fontSize: 76),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 17,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    buttonText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyGameCompletedPage extends StatelessWidget {
  final int totalAnswers;

  const DailyGameCompletedPage({
    super.key,
    required this.totalAnswers,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const Text(
                '🎉',
                style: TextStyle(fontSize: 76),
              ),
              const SizedBox(height: 24),
              const Text(
                'Reto completado',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Has respondido $totalAnswers preguntas. Tus respuestas se revelarán mañana.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 17,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Entonces descubrirás si tú y la comunidad teníais razón.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Vuelve mañana para descubrir tus resultados.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'VOLVER AL INICIO',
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
        ),
      ),
    );
  }
}