import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/avatars/app_avatar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_screen.dart';
import '../../core/widgets/app_snack_bar.dart';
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
  static const ChallengeService _challengeService = ChallengeService();

  late final Future<ChallengeQuestionModel> _questionFuture;

  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _questionFuture = _loadRandomQuestion();
  }

  Future<ChallengeQuestionModel> _loadRandomQuestion() async {
    final snapshot =
    await FirebaseFirestore.instance.collection('challenge_questions').get();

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

      AppSnackBar.show(
        context,
        title: 'Desafío enviado',
        message: '${widget.friendUsername} recibirá tu reto.',
        type: AppSnackBarType.success,
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'No se pudo enviar',
        message: 'Recuerda que solo puedes enviar un desafío al día.',
        type: AppSnackBarType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  String _avatarEmoji(String avatar) {
    return AppAvatar.fromId(avatar).emoji;
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Enviar desafío',
      child: FutureBuilder<ChallengeQuestionModel>(
        future: _questionFuture,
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
              _ChallengeHeader(
                friendUsername: widget.friendUsername,
                friendAvatarEmoji: _avatarEmoji(widget.friendAvatar),
              ),
              const SizedBox(height: 20),
              _ChallengeRuleCard(),
              const SizedBox(height: 20),
              _QuestionPreviewCard(question: question),
              const SizedBox(height: 24),
              AppButton(
                text: 'ENVIAR DESAFÍO',
                icon: Icons.sports_martial_arts_rounded,
                type: AppButtonType.reward,
                isLoading: _isSending,
                onTap: _isSending ? null : () => _sendChallenge(question),
              ),
              const SizedBox(height: 14),
              const Text(
                'Tu amigo verá si acierta cuando responda. Si falla, ganas tú los puntos.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChallengeHeader extends StatelessWidget {
  final String friendUsername;
  final String friendAvatarEmoji;

  const _ChallengeHeader({
    required this.friendUsername,
    required this.friendAvatarEmoji,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: AppCardType.highlighted,
      showShadow: true,
      child: Row(
        children: [
          Text(
            friendAvatarEmoji,
            style: const TextStyle(fontSize: 54),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vas a retar a',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  friendUsername,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeRuleCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const AppCard(
      type: AppCardType.warning,
      child: Row(
        children: [
          Text(
            '⚔️',
            style: TextStyle(fontSize: 34),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Si tu amigo falla, ganas tú. Si acierta, gana él. Solo puedes enviar un desafío al día.',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionPreviewCard extends StatelessWidget {
  final ChallengeQuestionModel question;

  const _QuestionPreviewCard({
    required this.question,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: AppCardType.reward,
      showShadow: true,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Badge(text: question.category),
              const SizedBox(width: 8),
              _Badge(text: question.difficulty),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            question.question,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'La respuesta correcta no se mostrará hasta que el desafío se resuelva.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;

  const _Badge({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.gold.withAlpha(35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.gold,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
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