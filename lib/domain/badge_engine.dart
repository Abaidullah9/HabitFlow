import 'package:flutter/material.dart';

import '../data/models/habit.dart';
import 'streak_engine.dart';

/// A badge definition. Badges are awarded by [BadgeEngine] based on user state.
class BadgeDef {
  const BadgeDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
}

/// Catalogue of every badge in the game, plus the award logic.
class BadgeEngine {
  const BadgeEngine();

  static const BadgeDef firstStep = BadgeDef(
    id: 'first_step',
    title: 'First Step',
    description: 'Complete a habit for the very first time.',
    icon: Icons.looks_one_outlined,
    color: Color(0xFF22C55E),
  );

  static const BadgeDef streak7 = BadgeDef(
    id: 'streak_7',
    title: 'Week Warrior',
    description: 'Reach a 7-day streak on any habit.',
    icon: Icons.local_fire_department_outlined,
    color: Color(0xFFF97316),
  );

  static const BadgeDef streak30 = BadgeDef(
    id: 'streak_30',
    title: 'Unbreakable',
    description: 'Reach a 30-day streak on any habit.',
    icon: Icons.whatshot,
    color: Color(0xFFEF4444),
  );

  static const BadgeDef streak100 = BadgeDef(
    id: 'streak_100',
    title: 'Centurion',
    description: 'Reach a 100-day streak on any habit.',
    icon: Icons.emoji_events_outlined,
    color: Color(0xFFEAB308),
  );

  static const BadgeDef habitMaster5 = BadgeDef(
    id: 'habits_5',
    title: 'Collector',
    description: 'Own five active habits at once.',
    icon: Icons.collections_bookmark_outlined,
    color: Color(0xFF3B82F6),
  );

  static const BadgeDef earlyRiser = BadgeDef(
    id: 'level_5',
    title: 'Rising Star',
    description: 'Reach level 5.',
    icon: Icons.star_outlined,
    color: Color(0xFF8B5CF6),
  );

  /// All badges, in display order.
  static const List<BadgeDef> all = [
    firstStep,
    streak7,
    streak30,
    streak100,
    habitMaster5,
    earlyRiser,
  ];

  static BadgeDef? byId(String id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Inspects the user's state and returns the list of badge ids they should
  /// currently hold (some may already be awarded). Pure function.
  List<String> evaluate({
    required List<Habit> habits,
    required int level,
    StreakEngine streakEngine = const StreakEngine(),
  }) {
    final earned = <String>[];
    final streaks = habits.map(streakEngine.currentStreak).toList();
    final bestStreak = streaks.isEmpty ? 0 : streaks.reduce((a, b) => a > b ? a : b);
    final anyCompleted = habits.any((h) => h.completionHistory.values.any((v) => v >= 1));

    if (anyCompleted) earned.add(firstStep.id);
    if (bestStreak >= 7) earned.add(streak7.id);
    if (bestStreak >= 30) earned.add(streak30.id);
    if (bestStreak >= 100) earned.add(streak100.id);
    if (habits.where((h) => !h.archived).length >= 5) {
      earned.add(habitMaster5.id);
    }
    if (level >= 5) earned.add(earlyRiser.id);
    return earned;
  }
}
