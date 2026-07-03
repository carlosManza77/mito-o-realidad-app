import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/competition/categories/competition_category.dart';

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

  final String categoryId;
  final String category;

  final String difficulty;

  final bool? receiverAnswer;
  final String status;
  final String? winnerUserId;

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
    required this.categoryId,
    required this.category,
    required this.difficulty,
    required this.receiverAnswer,
    required this.status,
    required this.winnerUserId,
    required this.points,
    required this.createdAt,
    required this.answeredAt,
    required this.expiresAt,
  });

  bool get isPending => status == ChallengeStatus.pending;

  bool get isAnswered => status == ChallengeStatus.answered;

  bool get isExpired => status == ChallengeStatus.expired;

  bool get hasExpired {
    final expirationDate = expiresAt;

    if (expirationDate == null) {
      return false;
    }

    return expirationDate.isBefore(DateTime.now());
  }

  bool get receiverWasCorrect =>
      receiverAnswer != null && receiverAnswer == correctAnswer;

  bool get wasWonByReceiver => winnerUserId == toUserId;

  bool get wasWonBySender => winnerUserId == fromUserId;

  String get correctAnswerText => correctAnswer ? 'REALIDAD' : 'MITO';

  String get receiverAnswerText {
    final answer = receiverAnswer;

    if (answer == null) {
      return 'Sin responder';
    }

    return answer ? 'REALIDAD' : 'MITO';
  }

  factory ChallengeModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('El desafío no existe.');
    }

    final rawCategoryName = _readString(
      data['category'],
      fallback: 'General',
    );

    final rawCategoryId = _readString(
      data['categoryId'],
      fallback: '',
    );

    final category = rawCategoryId.isNotEmpty
        ? CompetitionCategory.fromId(rawCategoryId)
        : CompetitionCategory.fromName(rawCategoryName);

    return ChallengeModel(
      id: document.id,
      gameDay: _readString(data['gameDay']),
      fromUserId: _readString(data['fromUserId']),
      fromUsername: _readString(
        data['fromUsername'],
        fallback: 'Usuario',
      ),
      fromAvatar: _readString(
        data['fromAvatar'],
        fallback: 'owl',
      ),
      toUserId: _readString(data['toUserId']),
      toUsername: _readString(
        data['toUsername'],
        fallback: 'Usuario',
      ),
      toAvatar: _readString(
        data['toAvatar'],
        fallback: 'owl',
      ),
      questionId: _readString(data['questionId']),
      question: _readString(data['question']),
      correctAnswer: data['correctAnswer'] == true,
      explanation: _readString(data['explanation']),
      categoryId: category.id,
      category: category.name,
      difficulty: _readString(
        data['difficulty'],
        fallback: 'hard',
      ),
      receiverAnswer: _readNullableBool(data['receiverAnswer']),
      status: _readString(
        data['status'],
        fallback: ChallengeStatus.pending,
      ),
      winnerUserId: _readNullableString(data['winnerUserId']),
      points: _readInt(
        data['points'],
        fallback: 15,
      ),
      createdAt: _timestampToDateTime(data['createdAt']),
      answeredAt: _timestampToDateTime(data['answeredAt']),
      expiresAt: _timestampToDateTime(data['expiresAt']),
    );
  }

  static String _readString(
      dynamic value, {
        String fallback = '',
      }) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return fallback;
  }

  static String? _readNullableString(dynamic value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  static bool? _readNullableBool(dynamic value) {
    if (value is bool) {
      return value;
    }

    return null;
  }

  static int _readInt(
      dynamic value, {
        required int fallback,
      }) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return fallback;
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