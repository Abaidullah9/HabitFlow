import 'package:hive_ce/hive.dart';

import '../../core/app_constants.dart';
import '../../core/utils/date_utils.dart';
import '../hive_setup.dart';
import '../models/user_stats.dart';

/// Owns the single [UserStats] document plus the small ledger of actions on
/// it (XP, badges, monthly streak-freeze budget).
class StatsRepository {
  StatsRepository();

  static const String _singleKey = 'me';

  Box<UserStats> get _box => statsBox;

  /// Loads (or lazily creates) the user's stats document.
  UserStats load() {
    var stats = _box.get(_singleKey);
    if (stats == null) {
      stats = UserStats();
      _box.put(_singleKey, stats);
    }
    return stats;
  }

  void _save(UserStats stats) => _box.put(_singleKey, stats);

  // ── XP ────────────────────────────────────────────────────────────────

  /// Adds [xp] (clamped at ≥ 0) and persists.
  UserStats addXp(int xp) {
    final s = load();
    s.totalXp = (s.totalXp + xp).clamp(0, 1 << 31);
    _save(s);
    return s;
  }

  // ── Badges ────────────────────────────────────────────────────────────

  /// Awards a badge idempotently. Returns `true` if it was newly added.
  bool awardBadge(String id) {
    final s = load();
    if (s.badges.contains(id)) return false;
    s.badges.add(id);
    _save(s);
    return true;
  }

  // ── Streak freeze budget ──────────────────────────────────────────────

  /// How many freezes the user has already used in the given month.
  int freezesUsedThisMonth() {
    final monthKey = _monthKey(DateTime.now());
    return load().streakFreezesUsedByMonth[monthKey] ?? 0;
  }

  /// Remaining freezes this month, honouring the global cap.
  int freezesRemainingThisMonth() =>
      AppConstants.streakFreezesPerMonth - freezesUsedThisMonth();

  /// Records that a freeze was used this month. Returns the new remaining
  /// count (negative means the caller exceeded the cap and should be rejected).
  int consumeFreeze() {
    final s = load();
    final monthKey = _monthKey(DateTime.now());
    s.streakFreezesUsedByMonth[monthKey] =
        (s.streakFreezesUsedByMonth[monthKey] ?? 0) + 1;
    _save(s);
    return AppConstants.streakFreezesPerMonth -
        s.streakFreezesUsedByMonth[monthKey]!;
  }

  // ── Daily reset bookkeeping ───────────────────────────────────────────

  /// The last date (key) the midnight reset ran for. `null` = never.
  String? lastResetDay() => load().lastResetCheck;

  /// Marks the reset as done for [day].
  void markResetDone(DateTime day) {
    final s = load();
    s.lastResetCheck = DateUtilsX.key(day);
    _save(s);
  }

  String _monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';
}
