import 'dates.dart';
import 'models.dart';

const int maxDailyFocusMinutes = 240;
const int minRewardedSessionMinutes = 5;
const int dailyStreakMinutes = 25;

int totalPoints(List<PointEntry> log) => log.fold(0, (t, e) => t + e.amount);

Set<String> productiveFocusDates(List<Session> sessions) {
  final byDate = <String, int>{};
  for (final s in sessions.where((s) => s.status != 'running')) {
    byDate[s.date] = (byDate[s.date] ?? 0) + s.minutes;
  }
  return byDate.entries
      .where((e) => e.value >= dailyStreakMinutes)
      .map((e) => e.key)
      .toSet();
}

int currentFocusStreak(String date, Set<String> productive) {
  var cursor = date;
  var streak = 0;
  while (productive.contains(cursor)) {
    streak++;
    cursor = addDays(cursor, -1);
  }
  // нэг өдөр өнжих grace
  if (productive.contains(addDays(cursor, -1))) {
    cursor = addDays(cursor, -1);
    while (productive.contains(cursor)) {
      streak++;
      cursor = addDays(cursor, -1);
    }
  }
  return streak;
}

String focusWeekStart(String date) => weekStart(date);

class Level {
  final int level, progress, required;
  const Level(this.level, this.progress, this.required);
}

Level levelProgress(int points) {
  var level = 1;
  var progress = points;
  var required = 170;
  while (progress >= required) {
    progress -= required;
    level++;
    required = 170 * level;
  }
  return Level(level, progress, required);
}
