import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_constants.dart';
import '../core/utils/date_utils.dart';
import '../data/models/habit.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../domain/badge_engine.dart';
import '../domain/xp_engine.dart';
import 'core_providers.dart';
import 'premium_providers.dart';
import 'stats_providers.dart';

/// All non-archived habits, kept in sync with Hive.
final habitsProvider =
    StateNotifierProvider<HabitsController, AsyncValue<List<Habit>>>(
  (ref) => HabitsController(ref),
);

class HabitsController extends StateNotifier<AsyncValue<List<Habit>>> {
  HabitsController(this._ref) : super(const AsyncValue.loading()) {
    _load();
  }

  final Ref _ref;

  HabitRepository get _repo => _ref.read(habitRepositoryProvider);
  StatsRepository get _stats => _ref.read(statsRepositoryProvider);
  bool get _premium => _ref.read(premiumProvider);

  void _load() {
    try {
      state = AsyncValue.data(_repo.all());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Adds a new habit. Free users are capped at one reminder.
  Future<Habit> addHabit(Habit habit) async {
    final effective = _enforceReminderLimit(habit);
    final list = _repo.upsert(effective);

    // Schedule notifications + award XP for creating a habit (small bump).
    await _ref
        .read(notificationServiceProvider)
        .syncHabitReminders(effective, premium: _premium);
    _stats.addXp(5);

    state = AsyncValue.data(list);
    _reevaluateBadges();
    return effective;
  }

  /// Edits an existing habit.
  Future<void> updateHabit(Habit habit) async {
    final effective = _enforceReminderLimit(habit);
    final list = _repo.upsert(effective);
    await _ref
        .read(notificationServiceProvider)
        .syncHabitReminders(effective, premium: _premium);
    state = AsyncValue.data(list);
  }

  /// Soft-deletes (archives) a habit and cancels its reminders.
  Future<void> archiveHabit(String id) async {
    await _ref.read(notificationServiceProvider).cancelHabitReminders(id);
    state = AsyncValue.data(_repo.archive(id));
  }

  /// Permanently deletes.
  Future<void> deleteHabit(String id) async {
    await _ref.read(notificationServiceProvider).cancelHabitReminders(id);
    state = AsyncValue.data(_repo.purge(id));
  }

  /// Toggles completion for [day] (today by default).
  Future<void> toggle(String id, {DateTime? day}) async {
    final target = day ?? DateUtilsX.today();
    final habit = _repo.getById(id);
    if (habit == null) return;
    final wasDone = habit.isCompleteOn(target);
    final list = _repo.toggle(id, target);

    // XP: award when newly completed, reclaim when unchecked.
    if (!wasDone) {
      _stats.addXp(AppConstants.xpPerCompletion);
    } else {
      _stats.addXp(-AppConstants.xpPerCompletion);
    }

    state = AsyncValue.data(list);
    _reevaluateBadges();
  }

  /// Increments a counter habit for [day].
  Future<void> increment(String id, {DateTime? day, int delta = 1}) async {
    final target = day ?? DateUtilsX.today();
    final habit = _repo.getById(id);
    if (habit == null) return;
    final wasDone = habit.isCompleteOn(target);
    final list = _repo.increment(id, target, delta);
    final nowDone = _repo.getById(id)?.isCompleteOn(target) ?? false;
    if (!wasDone && nowDone) {
      _stats.addXp(AppConstants.xpPerCompletion);
    }
    state = AsyncValue.data(list);
    _reevaluateBadges();
  }

  /// Sets an explicit counter value for [day].
  Future<void> setCounter(String id, int value, {DateTime? day}) async {
    final target = day ?? DateUtilsX.today();
    final habit = _repo.getById(id);
    if (habit == null) return;
    final wasDone = habit.isCompleteOn(target);
    final list = _repo.setValue(id, target, value.clamp(0, 1 << 30));
    final nowDone = _repo.getById(id)?.isCompleteOn(target) ?? false;
    if (!wasDone && nowDone) {
      _stats.addXp(AppConstants.xpPerCompletion);
    }
    state = AsyncValue.data(list);
    _reevaluateBadges();
  }

  /// Applies a streak freeze (premium only). Returns `false` if the monthly
  /// budget is exhausted or the feature isn't unlocked.
  Future<bool> applyStreakFreeze(String id, DateTime day) async {
    if (!_premium) return false;
    if (_stats.freezesRemainingThisMonth() <= 0) return false;
    _stats.consumeFreeze();
    state = AsyncValue.data(_repo.applyStreakFreeze(id, day));
    return true;
  }

  /// Force a refresh from Hive (used after cloud restore).
  void refresh() => _load();

  // Enforces the free-tier "1 reminder" limit on the client side.
  Habit _enforceReminderLimit(Habit h) {
    if (_premium) return h;
    if (h.reminderTimes.length <= 1) return h;
    return h.copyWith(
        reminderTimes: h.reminderTimes.take(1).toList());
  }

  void _reevaluateBadges() {
    final stats = _stats.load();
    final habits = _repo.all();
    final level = const XpEngine().levelFor(stats.totalXp);
    final earned = const BadgeEngine()
        .evaluate(habits: habits, level: level);
    var changed = false;
    for (final id in earned) {
      if (_stats.awardBadge(id)) changed = true;
    }
    if (changed) {
      // Touch stats so listeners rebuild.
      _ref.invalidate(statsProvider);
    }
  }
}
