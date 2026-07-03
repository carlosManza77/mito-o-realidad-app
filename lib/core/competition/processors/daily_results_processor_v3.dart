import '../models/daily_results_progress_event.dart';

abstract class DailyResultsProcessorV3 {
  Future<void> process({
    required DailyResultsProgressEvent event,
  });
}