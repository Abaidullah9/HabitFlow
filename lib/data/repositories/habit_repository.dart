import 'package:hive_ce/hive.dart';

import '../../core/app_constants.dart';
import '../../core/enums.dart';
import '../../core/utils/date_utils.dart';
import '../hive_setup.dart';
import '../models/habit.dart';

/// Single source of truth for habit persistence.
///
/// Wraps the Hive [habitsBox] so the rest of the app never touches storage
/// directly. All mutations return the new list so Riverpod providers can emit
/// a fresh, immutable view.
class HabitRepository {
  HabitRepository();

  Box<dynamic> get _box => habitsBox;

  /// Reads every non-archived habit, newest-first.
  List<Habit> all() {
    final list = _box.values
        .whereType<Habit>()
        .where((h) => !h.archived)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Reads absolutely everything including archived habits (used by sync).
  List<Habit> allIncludingArchived() =>
      _box.values.whereType<Habit>().toList();

  Habit? getById(String id) => _box.get(id) as Habit?;

  /// Inserts or replaces a habit by id.
  List<Habit> upsert(Habit habit) {
    _box.put(habit.id, habit);
    return all();
  }

  /// Soft-deletes by marking archived. Hard-delete via [purge].
  List<Habit> archive(String id) {
    final h = getById(id);
    if (h != null) _box.put(id, h.copyWith(archived: true));
    return all();
  }

  /// Permanently removes a habit.
  List<Habit> purge(String id) {
    _box.delete(id);
    return all();
  }

  // ── Completion mutations ──────────────────────────────────────────────

  /// Sets the completion value for [day]. Returns the new habit list.
  List<Habit> setValue(String id, DateTime day, int value) {
    final h = getById(id);
    if (h == null) return all();
    final history = Map<String, int>.from(h.completionHistory);
    history[DateUtilsX.key(day)] = value;
    return upsert(h.copyWith(completionHistory: history));
  }

  /// Increments a counter habit for [day] by [delta] (clamped at ≥ 0).
  /// No-op for [HabitType.yesNo] habits.
  List<Habit> increment(String id, DateTime day, int delta) {
    final h = getById(id);
    if (h == null || h.type != HabitType.counter) return all();
    final current = h.valueFor(day) ?? 0;
    return setValue(id, day, (current + delta).clamp(0, 1 << 31));
  }

  /// Toggles a yes/no habit for [day] (or marks a counter complete/incomplete).
  List<Habit> toggle(String id, DateTime day) {
    final h = getById(id);
    if (h == null) return all();
    final done = h.isCompleteOn(day);
    final value = switch (h.type) {
      HabitType.yesNo => done ? 0 : 1,
      HabitType.counter => done ? 0 : (h.targetCount ?? 1),
    };
    return setValue(id, day, value);
  }

  /// Applies a streak-freeze to [day] (premium feature). Returns the new list.
  /// Caller is responsible for enforcing the monthly cap via [StatsRepository].
  List<Habit> applyStreakFreeze(String id, DateTime day) {
    final h = getById(id);
    if (h == null) return all();
    final freezes = Set<String>.from(h.streakFreezeDates)
      ..add(DateUtilsX.key(day));
    return upsert(h.copyWith(streakFreezeDates: freezes));
  }

  // ── Bulk operations (sync / reset) ────────────────────────────────────

  /// Replaces the entire habit set. Used by cloud restore.
  Future<void> replaceAll(List<Habit> habits) async {
    await _box.clear();
    await _box.putAll({for (final h in habits) h.id: h});
  }

  /// A UUID-ish id good enough for a local-first app.
  static String newId() =>
      'h_${DateTime.now().microsecondsSinceEpoch}_${(Object.hash(
        DateTime.now(),
        AppConstants.appName,
      ) & 0xFFFFFFFF).toRadixString(36)}';
}
