import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeQuestionModel {
  final String id;
  final String question;
  final bool correctAnswer;
  final String explanation;
  final String category;
  final String difficulty;

  const ChallengeQuestionModel({
    required this.id,
    required this.question,
    required this.correctAnswer,
    required this.explanation,
    required this.category,
    required this.difficulty,
  });

  factory ChallengeQuestionModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('La pregunta de desafío no existe.');
    }

    return ChallengeQuestionModel(
      id: data['id'] ?? document.id,
      question: data['question'] ?? '',
      correctAnswer: data['correctAnswer'] == true,
      explanation: data['explanation'] ?? '',
      category: data['category'] ?? 'General',
      difficulty: data['difficulty'] ?? 'hard',
    );
  }
}