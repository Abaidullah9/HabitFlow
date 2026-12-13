import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/enums.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/habit.dart';
import '../../domain/streak_engine.dart';
import 'circular_check.dart';
import 'habit_visual.dart';

/// A single row representing today's status for a habit.
///
/// Tapping the circular check toggles a yes/no habit or marks a counter habit
/// complete. Long-press opens the edit sheet (handled by the caller).
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.day,
    required this.onToggle,
    this.onIncrement,
    this.onDecrement,
    this.onTap,
  });

  final Habit habit;
  final DateTime day;
  final VoidCallback onToggle;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = HabitVisual.colorFor(habit, theme.brightness);
    final done = habit.isCompleteOn(day);
    final streak = const StreakEngine().currentStreak(habit);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              HabitAvatar(habit: habit),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: done ? TextDecoration.lineThrough : null,
                        color: done
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _CategoryChip(category: habit.category),
                        if (streak > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.local_fire_department_rounded,
                                  size: 14, color: color),
                              const SizedBox(width: 2),
                              Text('$streak day${streak == 1 ? '' : 's'}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                      color: color,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        if (habit.type == HabitType.counter)
                          Text(
                            '${habit.valueFor(day) ?? 0}'
                            '/${habit.targetCount ?? 1}'
                            '${habit.unit != null ? ' ${habit.unit}' : ''}',
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (habit.type == HabitType.counter && !done) ...[
                _CounterButton(
                  icon: Icons.remove_rounded,
                  onTap: onDecrement,
                  color: color,
                ),
                _CounterButton(
                  icon: Icons.add_rounded,
                  onTap: onIncrement,
                  color: color,
                ),
              ],
              const SizedBox(width: 4),
              CircularProgressCheck(
                completed: done,
                progress: _counterProgress(),
                color: color,
                onTap: onToggle,
              ),
            ],
          ),
        ),
      ),
    )
        .animate(key: ValueKey(habit.id))
        .fadeIn(duration: 220.ms)
        .slideY(begin: 0.04, end: 0);
  }

  double _counterProgress() {
    if (habit.type != HabitType.counter) return 0;
    final target = habit.targetCount ?? 1;
    final current = habit.valueFor(DateUtilsX.today()) ?? 0;
    if (target <= 0) return 0;
    return (current / target).clamp(0.0, 1.0);
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});
  final HabitCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        category.label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: category.color,
        ),
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({
    required this.icon,
    required this.onTap,
    required this.color,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.12),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
