import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models/challenge_question_model.dart';

class ChallengeRepository {
  const ChallengeRepository();

  static final Random _random = Random();

  Future<ChallengeQuestionModel> loadUnusedRandomQuestion() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No hay usuario autenticado.');
    }

    return loadUnusedRandomQuestionForUser(user.uid);
  }

  Future<ChallengeQuestionModel> loadUnusedRandomQuestionForPair({
    required String fromUserId,
    required String toUserId,
    String? categoryId,
  }) async {
    final firestore = FirebaseFirestore.instance;

    final fromDoc = await firestore.collection('users').doc(fromUserId).get();
    final toDoc = await firestore.collection('users').doc(toUserId).get();

    final fromUsedIds = _readStringList(
      fromDoc.data()?['usedChallengeQuestionIds'],
    );

    final toUsedIds = _readStringList(
      toDoc.data()?['usedChallengeQuestionIds'],
    );

    final combinedUsedIds = {
      ...fromUsedIds,
      ...toUsedIds,
    };

    final questionsSnapshot = await firestore
        .collection('challenge_questions')
        .where('active', isEqualTo: true)
        .get();

    final filteredDocs = _filterByCategory(
      docs: questionsSnapshot.docs,
      categoryId: categoryId,
    );

    if (filteredDocs.isEmpty) {
      throw Exception('No hay preguntas activas para esta categoría.');
    }

    final availableDocs = filteredDocs
        .where((doc) => !combinedUsedIds.contains(doc.id))
        .toList();

    if (availableDocs.isNotEmpty) {
      final document = availableDocs[_random.nextInt(availableDocs.length)];
      return ChallengeQuestionModel.fromFirestore(document);
    }

    await _resetUsedQuestionsForUser(fromUserId);
    await _resetUsedQuestionsForUser(toUserId);

    final document = filteredDocs[_random.nextInt(filteredDocs.length)];

    return ChallengeQuestionModel.fromFirestore(document);
  }

  Future<ChallengeQuestionModel> loadUnusedRandomQuestionForUser(
      String userId, {
        String? categoryId,
      }) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);

    final userDoc = await userRef.get();
    final userData = userDoc.data() ?? {};

    final usedIds = _readStringList(userData['usedChallengeQuestionIds']);

    final questionsSnapshot = await firestore
        .collection('challenge_questions')
        .where('active', isEqualTo: true)
        .get();

    final filteredDocs = _filterByCategory(
      docs: questionsSnapshot.docs,
      categoryId: categoryId,
    );

    if (filteredDocs.isEmpty) {
      throw Exception('No hay preguntas activas para esta categoría.');
    }

    final availableDocs = filteredDocs
        .where((doc) => !usedIds.contains(doc.id))
        .toList();

    if (availableDocs.isEmpty) {
      await _resetUsedQuestionsForUser(userId);

      final document = filteredDocs[_random.nextInt(filteredDocs.length)];

      return ChallengeQuestionModel.fromFirestore(document);
    }

    final document = availableDocs[_random.nextInt(availableDocs.length)];

    return ChallengeQuestionModel.fromFirestore(document);
  }

  void markQuestionAsUsedInBatch({
    required WriteBatch batch,
    required String userId,
    required String questionId,
  }) {
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

    batch.set(
      userRef,
      {
        'usedChallengeQuestionIds': FieldValue.arrayUnion([questionId]),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> markQuestionAsUsed({
    required String questionId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      {
        'usedChallengeQuestionIds': FieldValue.arrayUnion([questionId]),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterByCategory({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    required String? categoryId,
  }) {
    final normalizedCategoryId = categoryId?.trim();

    if (normalizedCategoryId == null || normalizedCategoryId.isEmpty) {
      return docs;
    }

    return docs.where((doc) {
      final question = ChallengeQuestionModel.fromFirestore(doc);
      return question.categoryId == normalizedCategoryId;
    }).toList();
  }

  Future<void> _resetUsedQuestionsForUser(String userId) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).set(
      {
        'usedChallengeQuestionIds': [],
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  List<String> _readStringList(dynamic value) {
    if (value is! List) {
      return [];
    }

    return value
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }
}