import 'package:flutter/material.dart';

/// How a habit is measured & checked off.
enum HabitType {
  /// Binary done/not-done, e.g. "Meditate".
  yesNo,
  /// Numeric counter with a daily target, e.g. "8 glasses of water".
  counter,
}

/// Logical grouping for a habit. Used for filtering, colour coding, and the
/// stats breakdown by category.
enum HabitCategory {
  health('Health', Icons.favorite_outline, Color(0xFF22C55E)),
  fitness('Fitness', Icons.fitness_center_outlined, Color(0xFFF97316)),
  study('Study', Icons.menu_book_outlined, Color(0xFF3B82F6)),
  work('Work', Icons.work_outline, Color(0xFF8B5CF6)),
  mindfulness('Mindfulness', Icons.self_improvement_outlined, Color(0xFFEC4899)),
  social('Social', Icons.people_outline, Color(0xFF06B6D4)),
  finance('Finance', Icons.savings_outlined, Color(0xFFEAB308)),
  other('Other', Icons.star_outline, Color(0xFF6B7280));

  const HabitCategory(this.label, this.icon, this.color);

  /// Human-readable label.
  final String label;
  /// Default icon shown in the UI.
  final IconData icon;
  /// Default accent colour for this category.
  final Color color;
}
