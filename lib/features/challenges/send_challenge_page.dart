import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_screen.dart';
import 'challenge_service.dart';
import 'models/challenge_question_model.dart';

class SendChallengePage extends StatefulWidget {
  final String friendId;
  final String friendUsername;
  final String friendAvatar;

  final String currentUsername;
  final String currentAvatar;

  const SendChallengePage({
    super.key,
    required this.friendId,
    required this.friendUsername,
    required this.friendAvatar,
    required this.currentUsername,
    required this.currentAvatar,
  });

  @override
  State<SendChallengePage> createState() => _SendChallengePageState();
}

class _SendChallengePageState extends State<SendChallengePage> {
  final ChallengeService _challengeService = const ChallengeService();

  bool _isSending = false;

  Future<ChallengeQuestionModel> _loadRandomQuestion() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('challenge_questions')
        .get();

    if (snapshot.docs.isEmpty) {
      throw Exception('No hay preguntas de desafío.');
    }

    final randomIndex = Random().nextInt(snapshot.docs.length);
    final document = snapshot.docs[randomIndex];

    return ChallengeQuestionModel.fromFirestore(document);
  }

  Future<void> _sendChallenge(ChallengeQuestionModel question) async {
    if (_isSending) return;

    setState(() {
      _isSending = true;
    });

    try {
      await _challengeService.sendChallenge(
        toUserId: widget.friendId,
        toUsername: widget.friendUsername,
        toAvatar: widget.friendAvatar,
        fromUsername: widget.currentUsername,
        fromAvatar: widget.currentAvatar,
        question: question,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Desafío enviado a ${widget.friendUsername}.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo enviar el desafío. Recuerda que solo puedes enviar uno al día.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Enviar desafío',
      child: FutureBuilder<ChallengeQuestionModel>(
        future: _loadRandomQuestion(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          if (snapshot.hasError) {
            return const _ChallengeMessage(
              icon: '⚠️',
              title: 'No se pudo cargar el desafío',
              message: 'Inténtalo de nuevo más tarde.',
            );
          }

          final question = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Reta a ${widget.friendUsername}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tu amigo tendrá que responder esta pregunta. Si falla, ganas tú.',
                style: TextStyle(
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
                      question.category,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      question.question,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Dificultad: ${question.difficulty}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _isSending ? null : () => _sendChallenge(question),
                  child: _isSending
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'ENVIAR DESAFÍO',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChallengeMessage extends StatelessWidget {
  final String icon;
  final String title;
  final String message;

  const _ChallengeMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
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
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}