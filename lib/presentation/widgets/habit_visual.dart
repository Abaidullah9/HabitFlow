import 'package:flutter/material.dart';

import '../../data/models/habit.dart';

/// Resolves a habit's display icon + colour, falling back to the category
/// defaults when the habit doesn't override them.
class HabitVisual {
  HabitVisual._();

  static IconData iconFor(Habit h) {
    final cp = h.iconCodePoint;
    if (cp != null) {
      return IconData(cp, fontFamily: 'MaterialIcons');
    }
    return h.category.icon;
  }

  static Color colorFor(Habit h, Brightness brightness) {
    final cv = h.colorValue;
    final base = cv != null ? Color(cv) : h.category.color;
    return base;
  }
}

/// Standard rounded avatar shown next to a habit title.
class HabitAvatar extends StatelessWidget {
  const HabitAvatar({
    super.key,
    required this.habit,
    this.size = 44,
  });

  final Habit habit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = HabitVisual.colorFor(habit, Theme.of(context).brightness);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        HabitVisual.iconFor(habit),
        color: color,
        size: size * 0.55,
      ),
    );
  }
}
