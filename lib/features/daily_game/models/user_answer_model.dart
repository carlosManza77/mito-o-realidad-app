class UserAnswerModel {
  final String questionId;
  final bool answer;

  const UserAnswerModel({
    required this.questionId,
    required this.answer,
  });

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'answer': answer,
    };
  }

  factory UserAnswerModel.fromMap(Map<String, dynamic> map) {
    return UserAnswerModel(
      questionId: map['questionId'] ?? '',
      answer: map['answer'] ?? false,
    );
  }
}