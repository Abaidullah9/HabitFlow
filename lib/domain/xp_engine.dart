import '../core/app_constants.dart';

/// Pure XP → level maths.
///
/// Curve: level 1 starts at 0 XP. Each subsequent level costs progressively
/// more: level `L` requires `floor(base * growth^(L-2))` XP to clear. So:
///   • clearing level 1 (→ reaching level 2) costs 100 XP
///   • clearing level 2 costs floor(100 * 1.35) = 135 XP
///   • clearing level 3 costs floor(135 * 1.35) = 182 XP, etc.
class XpEngine {
  const XpEngine();

  /// XP needed to clear level [level] (i.e. advance from [level] to [level]+1).
  int _spanForLevel(int level) {
    var span = AppConstants.baseXpPerLevel.toDouble();
    for (var i = 1; i < level; i++) {
      span *= AppConstants.xpGrowthFactor;
    }
    return span.floor();
  }

  /// The level the user currently sits at for [totalXp].
  int levelFor(int totalXp) {
    var level = 1;
    var remaining = totalXp;
    while (remaining >= _spanForLevel(level)) {
      remaining -= _spanForLevel(level);
      level++;
    }
    return level;
  }

  /// XP accumulated *within* the current level (toward the next).
  int xpIntoCurrentLevel(int totalXp) {
    var level = 1;
    var remaining = totalXp;
    while (remaining >= _spanForLevel(level)) {
      remaining -= _spanForLevel(level);
      level++;
    }
    return remaining;
  }

  /// XP required to clear the current level.
  int xpForNextLevel(int totalXp) =>
      _spanForLevel(levelFor(totalXp));

  /// 0.0–1.0 progress through the current level.
  double levelProgress(int totalXp) {
    final span = xpForNextLevel(totalXp);
    if (span == 0) return 0;
    return (xpIntoCurrentLevel(totalXp) / span).clamp(0.0, 1.0);
  }

  /// A short, motivational level title (purely cosmetic).
  String titleForLevel(int level) {
    const titles = [
      'Novice', 'Apprentice', 'Adept', 'Routine-Builder', 'Disciplined',
      'Consistent', 'Committed', 'Iron Will', 'Unstoppable', 'Habit Master',
    ];
    if (level <= 0) return titles.first;
    final idx = ((level - 1) ~/ 5).clamp(0, titles.length - 1);
    return titles[idx];
  }
}
