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

    if (questionsSnapshot.docs.isEmpty) {
      throw Exception('No hay preguntas de desafío activas.');
    }

    final availableDocs = questionsSnapshot.docs
        .where((doc) => !combinedUsedIds.contains(doc.id))
        .toList();

    if (availableDocs.isNotEmpty) {
      final document = availableDocs[_random.nextInt(availableDocs.length)];
      return ChallengeQuestionModel.fromFirestore(document);
    }

    await _resetUsedQuestionsForUser(fromUserId);
    await _resetUsedQuestionsForUser(toUserId);

    final document =
    questionsSnapshot.docs[_random.nextInt(questionsSnapshot.docs.length)];

    return ChallengeQuestionModel.fromFirestore(document);
  }

  Future<ChallengeQuestionModel> loadUnusedRandomQuestionForUser(
      String userId,
      ) async {
    final firestore = FirebaseFirestore.instance;
    final userRef = firestore.collection('users').doc(userId);

    final userDoc = await userRef.get();
    final userData = userDoc.data() ?? {};

    final usedIds = _readStringList(userData['usedChallengeQuestionIds']);

    final questionsSnapshot = await firestore
        .collection('challenge_questions')
        .where('active', isEqualTo: true)
        .get();

    if (questionsSnapshot.docs.isEmpty) {
      throw Exception('No hay preguntas de desafío activas.');
    }

    final availableDocs = questionsSnapshot.docs
        .where((doc) => !usedIds.contains(doc.id))
        .toList();

    if (availableDocs.isEmpty) {
      await _resetUsedQuestionsForUser(userId);

      final document =
      questionsSnapshot.docs[_random.nextInt(questionsSnapshot.docs.length)];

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