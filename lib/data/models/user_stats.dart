/// Persistent player/gamification state for the signed-in (or local) user.
///
/// Stored in its own Hive box so it survives habit edits/deletes. The XP &
/// level math lives in [XpEngine] (domain layer); this struct is just the
/// persisted ledger.
class UserStats {
  UserStats({
    this.totalXp = 0,
    this.badges = const [],
    this.streakFreezesUsedByMonth = const {},
    this.lastResetCheck,
  });

  /// Lifetime XP. Level is derived from this — never stored directly.
  int totalXp;

  /// Badge ids the user has earned. See [BadgeEngine] for definitions.
  List<String> badges;

  /// Map of `yyyy-MM` → number of streak freezes used that month.
  /// Capped at [AppConstants.streakFreezesPerMonth].
  Map<String, int> streakFreezesUsedByMonth;

  /// Last time the daily-midnight reset was performed (normalised date key).
  String? lastResetCheck;

  UserStats copy() => UserStats(
        totalXp: totalXp,
        badges: List.of(badges),
        streakFreezesUsedByMonth: Map.of(streakFreezesUsedByMonth),
        lastResetCheck: lastResetCheck,
      );
}
