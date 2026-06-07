import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeModel {
  final String id;

  final String gameDay;

  final String fromUserId;
  final String fromUsername;
  final String fromAvatar;

  final String toUserId;
  final String toUsername;
  final String toAvatar;

  final String questionId;
  final String question;
  final bool correctAnswer;
  final String explanation;
  final String category;
  final String difficulty;

  final bool? receiverAnswer;
  final String status;

  final int points;

  final DateTime? createdAt;
  final DateTime? answeredAt;
  final DateTime? expiresAt;

  const ChallengeModel({
    required this.id,
    required this.gameDay,
    required this.fromUserId,
    required this.fromUsername,
    required this.fromAvatar,
    required this.toUserId,
    required this.toUsername,
    required this.toAvatar,
    required this.questionId,
    required this.question,
    required this.correctAnswer,
    required this.explanation,
    required this.category,
    required this.difficulty,
    required this.receiverAnswer,
    required this.status,
    required this.points,
    required this.createdAt,
    required this.answeredAt,
    required this.expiresAt,
  });

  bool get isPending => status == ChallengeStatus.pending;

  bool get isAnswered => status == ChallengeStatus.answered;

  bool get isExpired => status == ChallengeStatus.expired;

  bool get receiverWasCorrect =>
      receiverAnswer != null && receiverAnswer == correctAnswer;

  factory ChallengeModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('El desafío no existe.');
    }

    return ChallengeModel(
      id: document.id,
      gameDay: data['gameDay'] ?? '',
      fromUserId: data['fromUserId'] ?? '',
      fromUsername: data['fromUsername'] ?? 'Usuario',
      fromAvatar: data['fromAvatar'] ?? 'owl',
      toUserId: data['toUserId'] ?? '',
      toUsername: data['toUsername'] ?? 'Usuario',
      toAvatar: data['toAvatar'] ?? 'owl',
      questionId: data['questionId'] ?? '',
      question: data['question'] ?? '',
      correctAnswer: data['correctAnswer'] == true,
      explanation: data['explanation'] ?? '',
      category: data['category'] ?? 'General',
      difficulty: data['difficulty'] ?? 'hard',
      receiverAnswer: data['receiverAnswer'],
      status: data['status'] ?? ChallengeStatus.pending,
      points: data['points'] ?? 15,
      createdAt: _timestampToDateTime(data['createdAt']),
      answeredAt: _timestampToDateTime(data['answeredAt']),
      expiresAt: _timestampToDateTime(data['expiresAt']),
    );
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }
}

class ChallengeStatus {
  static const String pending = 'pending';
  static const String answered = 'answered';
  static const String expired = 'expired';

  const ChallengeStatus._();
}