class GameDayService {
  const GameDayService();

  static const int resetHour = 7;

  String getCurrentGameDay() {
    return getGameDayFromDateTime(DateTime.now());
  }

  String getYesterdayGameDay() {
    final now = DateTime.now();
    final currentGameDayDate = _getGameDayDate(now);
    final yesterdayGameDayDate =
    currentGameDayDate.subtract(const Duration(days: 1));

    return _formatDate(yesterdayGameDayDate);
  }

  String getGameDayFromDateTime(DateTime dateTime) {
    final gameDayDate = _getGameDayDate(dateTime);
    return _formatDate(gameDayDate);
  }

  DateTime _getGameDayDate(DateTime dateTime) {
    final localDateTime = dateTime.toLocal();

    if (localDateTime.hour < resetHour) {
      return DateTime(
        localDateTime.year,
        localDateTime.month,
        localDateTime.day,
      ).subtract(const Duration(days: 1));
    }

    return DateTime(
      localDateTime.year,
      localDateTime.month,
      localDateTime.day,
    );
  }

  DateTime parseGameDay(String gameDay) {
    final parts = gameDay.split('-');

    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  bool isConsecutiveGameDay({
    required String previousGameDay,
    required String currentGameDay,
  }) {
    final previous = parseGameDay(previousGameDay);
    final current = parseGameDay(currentGameDay);

    return current.difference(previous).inDays == 1;
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}