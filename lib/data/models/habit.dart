import '../../core/enums.dart';
import '../../core/utils/date_utils.dart';

/// A single habit, plus its full completion history.
///
/// The model is plain Dart and knows nothing about Hive — the
/// [HabitEntityAdapter] (see `data/adapters`) is what serialises it. That keeps
/// the domain persistence-agnostic and trivially testable.
///
/// Completion history is stored as a map of `yyyy-MM-dd` → value:
///   • [HabitType.yesNo]   → 1 = done, 0 = skipped/missed (absent = not yet)
///   • [HabitType.counter] → the count achieved that day
class Habit {
  Habit({
    required this.id,
    required this.title,
    required this.type,
    required this.category,
    this.targetCount,
    this.unit,
    this.iconCodePoint,
    this.colorValue,
    required this.createdAt,
    required this.reminderTimes,
    this.completionHistory = const {},
    this.streakFreezeDates = const {},
    this.archived = false,
  });

  /// Stable unique id.
  final String id;
  final String title;
  final HabitType type;
  final HabitCategory category;

  /// For [HabitType.counter]: the daily goal (e.g. 8). `null` for yes/no.
  final int? targetCount;
  /// Optional unit label for counters (e.g. "glasses", "pages").
  final String? unit;
  /// Material icon code point; `null` → fall back to the category default.
  final int? iconCodePoint;
  /// Override colour; `null` → fall back to the category default.
  final int? colorValue;

  final DateTime createdAt;

  /// Times-of-day (24h) at which to fire a local notification.
  /// Free tier: at most one. Premium: any number.
  final List<ReminderTime> reminderTimes;

  /// `yyyy-MM-dd` → completion value (int).
  final Map<String, int> completionHistory;

  /// Dates the user applied a premium "streak freeze" on (keyed `yyyy-MM-dd`).
  final Set<String> streakFreezeDates;

  final bool archived;

  // ── Convenience helpers (pure, return new instances) ──────────────────

  Habit copyWith({
    String? title,
    HabitType? type,
    HabitCategory? category,
    int? targetCount,
    String? unit,
    int? iconCodePoint,
    int? colorValue,
    List<ReminderTime>? reminderTimes,
    Map<String, int>? completionHistory,
    Set<String>? streakFreezeDates,
    bool? archived,
    bool clearTargetCount = false,
    bool clearUnit = false,
  }) {
    return Habit(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      category: category ?? this.category,
      targetCount: clearTargetCount ? null : (targetCount ?? this.targetCount),
      unit: clearUnit ? null : (unit ?? this.unit),
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt,
      reminderTimes: reminderTimes ?? this.reminderTimes,
      completionHistory: completionHistory ?? this.completionHistory,
      streakFreezeDates: streakFreezeDates ?? this.streakFreezeDates,
      archived: archived ?? this.archived,
    );
  }

  /// Value recorded for a given day, or `null` if nothing logged.
  int? valueFor(DateTime day) => completionHistory[DateUtilsX.key(day)];

  /// Whether the habit is complete on [day].
  bool isCompleteOn(DateTime day) {
    final v = valueFor(day);
    if (v == null) return false;
    switch (type) {
      case HabitType.yesNo:
        return v >= 1;
      case HabitType.counter:
        final target = targetCount ?? 1;
        return v >= target;
    }
  }

  /// Whether a value has been logged at all (done *or* explicitly set to 0).
  bool hasLogOn(DateTime day) =>
      completionHistory.containsKey(DateUtilsX.key(day));

  @override
  String toString() => 'Habit($id, "$title", $type)';
}

/// A wall-clock time of day used for a reminder.
class ReminderTime {
  const ReminderTime({required this.hour, required this.minute});
  final int hour; // 0..23
  final int minute; // 0..59

  /// Notification id derived from habit+time, for stable scheduling.
  int get stableId => hour * 60 + minute;

  String toLabel() {
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final amPm = hour < 12 ? 'AM' : 'PM';
    return '$h:${minute.toString().padLeft(2, '0')} $amPm';
  }

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
