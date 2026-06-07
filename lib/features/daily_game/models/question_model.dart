class QuestionModel {
  final String id;
  final String question;
  final bool correctAnswer;
  final String explanation;
  final String category;

  const QuestionModel({
    required this.id,
    required this.question,
    required this.correctAnswer,
    required this.explanation,
    required this.category,
  });

  factory QuestionModel.fromMap(Map<String, dynamic> map) {
    return QuestionModel(
      id: map['id'] ?? '',
      question: map['question'] ?? '',
      correctAnswer: map['correctAnswer'] ?? false,
      explanation: map['explanation'] ?? '',
      category: map['category'] ?? '',
    );
  }
}