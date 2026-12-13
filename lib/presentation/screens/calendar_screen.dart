import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/habit.dart';
import '../../domain/streak_engine.dart';
import '../../providers/habit_providers.dart';
import '../../providers/premium_providers.dart';
import '../widgets/habit_visual.dart';
import '../widgets/premium_chip.dart';

/// A monthly calendar of completions for a single habit, with streak-freeze
/// support (premium).
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, required this.habitId});
  final String habitId;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _month = DateTime(DateTime.now().year, DateTime.now().month);
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsProvider).valueOrNull ?? const <Habit>[];
    final habit = habits.firstWhere(
      (h) => h.id == widget.habitId,
      orElse: () => habits.isEmpty
          ? Habit(
              id: '',
              title: 'Unknown',
              type: HabitType.yesNo,
              category: HabitCategory.other,
              createdAt: DateTime.now(),
              reminderTimes: const [])
          : habits.first,
    );
    final theme = Theme.of(context);
    final color = HabitVisual.colorFor(habit, theme.brightness);

    final engine = const StreakEngine();
    final current = engine.currentStreak(habit);
    final best = engine.bestStreak(habit);
    final rate = engine.successRate(habit, days: 30);

    return Scaffold(
      appBar: AppBar(title: Text(habit.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatTile(
                    label: 'Current', value: '$current', color: color),
              ),
              Expanded(
                child: _StatTile(
                    label: 'Best', value: '$best', color: AppColors.warning),
              ),
              Expanded(
                child: _StatTile(
                    label: '30-day rate',
                    value: '${(rate * 100).round()}%',
                    color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MonthNav(
            month: _month,
            onPrev: () => setState(
                () => _month = DateTime(_month.year, _month.month - 1)),
            onNext: () => setState(
                () => _month = DateTime(_month.year, _month.month + 1)),
          ),
          const SizedBox(height: 8),
          _MonthGrid(month: _month, habit: habit, color: color),
          const SizedBox(height: 16),
          _StreakFreezeCard(habit: habit),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(value,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _MonthNav extends StatelessWidget {
  const _MonthNav({
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Center(
            child: Text(DateUtilsX.monthYear(month),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
          ),
        ),
        IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid(
      {required this.month, required this.habit, required this.color});

  final DateTime month;
  final Habit habit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final days = DateUtilsX.daysInMonth(month);
    final firstWeekday =
        DateTime(month.year, month.month, 1).weekday; // Mon=1..Sun=7
    final leading = firstWeekday % 7; // shift so column 0 is Sunday
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cells = <Widget>[];
    const weekLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    for (final l in weekLabels) {
      cells.add(Center(
        child: Text(l,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ));
    }
    for (var i = 0; i < leading; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (final d in days) {
      final done = habit.isCompleteOn(d);
      final frozen = habit.streakFreezeDates.contains(DateUtilsX.key(d));
      final isFuture = d.isAfter(DateUtilsX.today());
      final existed = !d.isBefore(DateUtilsX.normalize(habit.createdAt));
      cells.add(_DayCell(
        day: d,
        done: done,
        frozen: frozen,
        color: color,
        dim: isFuture || !existed,
        isDark: isDark,
      ));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1,
          children: cells,
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.done,
    required this.frozen,
    required this.color,
    required this.dim,
    required this.isDark,
  });

  final DateTime day;
  final bool done;
  final bool frozen;
  final Color color;
  final bool dim;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: done
            ? color
            : frozen
                ? AppColors.info.withOpacity(0.25)
                : (theme.colorScheme.surfaceContainerHighest.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(10),
        border: DateUtilsX.isToday(day)
            ? Border.all(color: color, width: 2)
            : null,
      ),
      alignment: Alignment.center,
      child: Opacity(
        opacity: dim ? 0.35 : 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                color: done ? Colors.white : theme.colorScheme.onSurface,
                fontWeight:
                    DateUtilsX.isToday(day) ? FontWeight.w900 : FontWeight.w600,
                fontSize: 13,
              ),
            ),
            if (frozen)
              Positioned(
                bottom: 2,
                right: 3,
                child: Icon(Icons.ac_unit_rounded,
                    size: 10, color: AppColors.info),
              ),
          ],
        ),
      ),
    );
  }
}

class _StreakFreezeCard extends ConsumerWidget {
  const _StreakFreezeCard({required this.habit});
  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(premiumProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.ac_unit_rounded, color: AppColors.info),
                const SizedBox(width: 8),
                Text('Streak freeze',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (!premium) const PremiumChip(compact: true),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Missed a day? Freeze it and your streak keeps going. '
              '1 free freeze per month.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (premium) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final yesterday =
                            DateUtilsX.today().subtract(const Duration(days: 1));
                        final ok = await ref
                            .read(habitsProvider.notifier)
                            .applyStreakFreeze(habit.id, yesterday);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok
                              ? 'Streak frozen for ${DateUtilsX.format(yesterday)}.'
                              : 'No freezes left this month.'),
                        ));
                      },
                      icon: const Icon(Icons.ac_unit_rounded),
                      label: const Text('Freeze yesterday'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
