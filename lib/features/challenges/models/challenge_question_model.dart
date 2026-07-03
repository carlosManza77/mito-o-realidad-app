import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/competition/categories/competition_category.dart';

class ChallengeQuestionModel {
  final String id;
  final String question;
  final bool correctAnswer;
  final String explanation;

  /// Identificador estable de la categoría (science, history...)
  final String categoryId;

  /// Nombre para mostrar
  final String categoryName;

  final String difficulty;

  const ChallengeQuestionModel({
    required this.id,
    required this.question,
    required this.correctAnswer,
    required this.explanation,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
  });

  factory ChallengeQuestionModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw Exception('La pregunta de desafío no existe.');
    }

    final rawCategory = (data['category'] ?? 'General').toString();

    final category = CompetitionCategory.fromName(rawCategory);

    return ChallengeQuestionModel(
      id: (data['id'] ?? document.id).toString(),
      question: (data['question'] ?? '').toString(),
      correctAnswer: data['correctAnswer'] == true,
      explanation: (data['explanation'] ?? '').toString(),
      categoryId: category.id,
      categoryName: category.name,
      difficulty: (data['difficulty'] ?? 'hard').toString(),
    );
  }
}