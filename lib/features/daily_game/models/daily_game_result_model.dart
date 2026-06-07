import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_answer_model.dart';

class DailyGameResultModel {
  final String userId;
  final String date;
  final bool completed;
  final bool pointsProcessed;
  final List<UserAnswerModel> answers;
  final DateTime completedAt;

  const DailyGameResultModel({
    required this.userId,
    required this.date,
    required this.completed,
    required this.pointsProcessed,
    required this.answers,
    required this.completedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'date': date,
      'completed': completed,
      'pointsProcessed': pointsProcessed,
      'answers': answers.map((answer) => answer.toMap()).toList(),
      'completedAt': Timestamp.fromDate(completedAt),
    };
  }
}