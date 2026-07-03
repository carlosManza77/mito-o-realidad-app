import '../models/challenge_progress_event.dart';

abstract class ChallengeProcessor {
  Future<void> process({
    required ChallengeProgressEvent event,
  });
}