export '../data/models/user_stats.dart' show UserStats;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/badge_engine.dart';
import '../domain/xp_engine.dart';
import 'core_providers.dart';
import 'habit_providers.dart';
import 'premium_providers.dart';

/// The persisted [UserStats] document. Invalidated whenever a habit changes or
/// a new badge is awarded, so the UI always reflects fresh XP.
final statsProvider = Provider<UserStatsView>((ref) {
  // Watch habits so XP / badge state recomputes when completions change.
  ref.watch(habitsProvider);
  ref.watch(premiumProvider);

  final repo = ref.watch(statsRepositoryProvider);
  final stats = repo.load();

  final xpEngine = const XpEngine();
  final level = xpEngine.levelFor(stats.totalXp);
  final into = xpEngine.xpIntoCurrentLevel(stats.totalXp);
  final span = xpEngine.xpForNextLevel(stats.totalXp);
  final progress = xpEngine.levelProgress(stats.totalXp);

  return UserStatsView(
    totalXp: stats.totalXp,
    level: level,
    levelTitle: xpEngine.titleForLevel(level),
    xpIntoLevel: into,
    xpForNextLevel: span,
    levelProgress: progress,
    badges: stats.badges,
    freezesRemaining: repo.freezesRemainingThisMonth(),
    freezesUsedThisMonth: repo.freezesUsedThisMonth(),
  );
});

/// Flattened, read-only view of the user's stats for the UI.
class UserStatsView {
  const UserStatsView({
    required this.totalXp,
    required this.level,
    required this.levelTitle,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    required this.levelProgress,
    required this.badges,
    required this.freezesRemaining,
    required this.freezesUsedThisMonth,
  });

  final int totalXp;
  final int level;
  final String levelTitle;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final double levelProgress;
  final List<String> badges;
  final int freezesRemaining;
  final int freezesUsedThisMonth;

  /// Convenience: the full badge definitions the user has earned.
  List<BadgeDef> get earnedBadges =>
      badges.map(BadgeEngine.byId).whereType<BadgeDef>().toList();
}
