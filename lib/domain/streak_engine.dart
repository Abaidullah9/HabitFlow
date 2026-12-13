import '../core/enums.dart';
import '../core/utils/date_utils.dart';
import '../data/models/habit.dart';

/// Pure streak math. No Flutter, no Hive — fully unit-testable.
///
/// Rules (from the spec):
///   • A streak counts consecutive days on which the habit was *completed*.
///   • Missing a day breaks the streak — *unless* the user spent a premium
///     "streak freeze" on that exact day, in which case the day is treated as
///     completed for streak purposes only (it does NOT retroactively mark the
///     habit done, only bridges the streak).
///   • The streak never includes "today" if today isn't done yet — it would be
///     confusing to show a streak that could still break before midnight.
class StreakEngine {
  const StreakEngine();

  /// Current streak ending today (or yesterday if today isn't done).
  int currentStreak(Habit h, {DateTime? now}) {
    final today = DateUtilsX.today();
    var cursor = today;

    // If today isn't complete (and not frozen), start counting from yesterday.
    if (!h.isCompleteOn(cursor) && !h.streakFreezeDates.contains(DateUtilsX.key(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    // Walk backwards, counting consecutive completed/frozen days.
    // Cap iterations to avoid pathological loops on bad data.
    for (var i = 0; i < 36500; i++) {
      final key = DateUtilsX.key(cursor);
      if (h.isCompleteOn(cursor) || h.streakFreezeDates.contains(key)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  /// Best streak ever recorded in the habit's history (frozen days counted).
  int bestStreak(Habit h) {
    if (h.completionHistory.isEmpty && h.streakFreezeDates.isEmpty) return 0;

    // Build the full set of "good" day keys (completed OR frozen).
    final goodDays = <String>{};
    for (final entry in h.completionHistory.entries) {
      final day = DateUtilsX.parseKey(entry.key);
      if (day == null) continue;
      switch (h.type) {
        case HabitType.yesNo:
          if (entry.value >= 1) goodDays.add(entry.key);
          break;
        case HabitType.counter:
          if (entry.value >= (h.targetCount ?? 1)) goodDays.add(entry.key);
          break;
      }
    }
    goodDays.addAll(h.streakFreezeDates);
    if (goodDays.isEmpty) return 0;

    // Sort the parsed dates and find the longest run of consecutive days.
    final days = goodDays
        .map(DateUtilsX.parseKey)
        .whereType<DateTime>()
        .toList()
      ..sort();
    var best = 1;
    var run = 1;
    for (var i = 1; i < days.length; i++) {
      if (DateUtilsX.daysBetween(days[i - 1], days[i]) == 1) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    return best;
  }

  /// Success rate over the last [days] days (0.0–1.0). Days before the habit
  /// existed don't count against the denominator.
  double successRate(Habit h, {int days = 30, DateTime? now}) {
    final window = DateUtilsX.lastDays(days, anchor: now);
    var eligible = 0;
    var done = 0;
    for (final d in window) {
      if (d.isBefore(DateUtilsX.normalize(h.createdAt))) continue;
      eligible++;
      if (h.isCompleteOn(d)) done++;
    }
    if (eligible == 0) return 0;
    return done / eligible;
  }
}
