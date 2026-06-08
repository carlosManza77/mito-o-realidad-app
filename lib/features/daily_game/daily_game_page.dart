import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/game_day/game_day_service.dart';
import '../../core/theme/app_colors.dart';
import 'models/daily_game_result_model.dart';
import 'models/question_model.dart';
import 'models/user_answer_model.dart';
import '../../core/widgets/character_message_card.dart';
import '../../core/sounds/app_sound_service.dart';
import '../../core/widgets/animated_game_button.dart';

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

      int streakToShow = 1;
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
        streakToShow = newStreak;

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
      await AppSoundService.playReward();
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DailyGameCompletedPage(
            totalAnswers: userAnswers.length,
            streak: streakToShow,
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
                  AnimatedGameButton(
                    onTap: () async {
                      await AppSoundService.playTap();
                      await _answerQuestion(false, questions);
                    },
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: OutlinedButton(
                        onPressed: () {},
                        child: const Text(
                          'MITO',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedGameButton(
                    onTap: () async {
                      await AppSoundService.playTap();
                      await _answerQuestion(true, questions);
                    },
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: () {},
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
  final int streak;

  bool get _hasStreakChest {
    return streak == 3 ||
        streak == 7 ||
        streak == 14 ||
        streak == 30;
  }

  String get _chestTitle {
    if (streak == 30) {
      return 'Cofre legendario desbloqueado';
    }

    if (streak == 14) {
      return 'Cofre épico desbloqueado';
    }

    if (streak == 7) {
      return 'Cofre especial desbloqueado';
    }

    return 'Cofre de racha desbloqueado';
  }

  const DailyGameCompletedPage({
    super.key,
    required this.totalAnswers,
    required this.streak,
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
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(35),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: AppColors.primary.withAlpha(120),
                    width: 2,
                  ),
                ),
                child: const Center(
                  child: Text(
                    '🎉',
                    style: TextStyle(fontSize: 82),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                '¡Misión completada!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Has completado las $totalAnswers preguntas de hoy.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 17,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.primary.withAlpha(90),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '🔥' * (streak > 5 ? 5 : streak),
                      style: const TextStyle(fontSize: 34),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$streak día${streak == 1 ? '' : 's'} seguidos',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Nova está impresionada. Sigue así.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const CharacterMessageCard(
                character: AppCharacter.nova,
                expression: AppCharacterExpression.celebrate,
                message:
                '¡Misión completada! Has mantenido tu racha. Mañana descubrirás si tú o la comunidad teníais razón.',
              ),
              if (_hasStreakChest) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161B22),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.gold.withAlpha(100),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '🎁',
                        style: TextStyle(fontSize: 56),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _chestTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Muy pronto podrás abrir cofres y conseguir recompensas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Text(
                'Mañana descubrirás quién tenía razón: tú o la comunidad.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                '🔥 No rompas tu racha. Vuelve mañana.',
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