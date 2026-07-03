import 'models/challenge_progress_event.dart';
import 'models/daily_results_progress_event.dart';
import 'processors/firestore_challenge_processor.dart';
import 'processors/firestore_daily_results_processor.dart';

class CompetitionEngine {
  const CompetitionEngine();

  static const FirestoreDailyResultsProcessor _dailyResultsProcessor =
  FirestoreDailyResultsProcessor();

  static const FirestoreChallengeProcessor _challengeProcessor =
  FirestoreChallengeProcessor();

  Future<void> processDailyResults({
    required DailyResultsProgressEvent event,
  }) async {
    await _dailyResultsProcessor.process(
      event: event,
    );
  }

  Future<void> processChallengeResolved({
    required ChallengeProgressEvent event,
  }) async {
    await _challengeProcessor.process(
      event: event,
    );
  }
}