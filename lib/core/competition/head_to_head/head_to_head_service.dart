import 'package:cloud_firestore/cloud_firestore.dart';

import 'head_to_head_model.dart';
import 'head_to_head_summary.dart';

class HeadToHeadService {
  const HeadToHeadService();

  Future<HeadToHeadModel?> loadHeadToHead({
    required String userAId,
    required String userBId,
  }) async {
    final pairId = buildPairId(
      userAId: userAId,
      userBId: userBId,
    );

    final doc = await FirebaseFirestore.instance
        .collection('head_to_head')
        .doc(pairId)
        .get();

    if (!doc.exists) {
      return null;
    }

    return HeadToHeadModel.fromFirestore(doc);
  }

  Future<HeadToHeadSummary> loadSummary({
    required String currentUserId,
    required String otherUserId,
  }) async {
    final headToHead = await loadHeadToHead(
      userAId: currentUserId,
      userBId: otherUserId,
    );

    if (headToHead == null) {
      return const HeadToHeadSummary(
        currentUserWins: 0,
        otherUserWins: 0,
        totalChallenges: 0,
        lastWinnerUserId: null,
      );
    }

    return HeadToHeadSummary(
      currentUserWins: headToHead.winsFor(currentUserId),
      otherUserWins: headToHead.winsFor(otherUserId),
      totalChallenges: headToHead.totalChallenges,
      lastWinnerUserId: headToHead.lastWinnerUserId,
    );
  }

  String buildPairId({
    required String userAId,
    required String userBId,
  }) {
    final ids = [userAId, userBId]..sort();
    return '${ids[0]}_${ids[1]}';
  }
}