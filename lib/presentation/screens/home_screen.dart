import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../data/models/habit.dart';
import '../../providers/habit_providers.dart';
import '../../providers/stats_providers.dart';
import '../widgets/habit_card.dart';
import '../widgets/xp_header.dart';

/// Today's habits — the main landing screen.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsProvider);
    final stats = ref.watch(statsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Today', style: Theme.of(context).textTheme.headlineSmall),
            Text(
              DateUtilsX.format(DateTime.now(), pattern: 'EEEE, MMM d'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
      body: habitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load: $e')),
        data: (habits) => habits.isEmpty
            ? _EmptyState(
                onAdd: () => Navigator.of(context).pushNamed('/add-habit'),
              )
            : _HabitsList(habits: habits, stats: stats),
      ),
    );
  }
}

class _HabitsList extends ConsumerWidget {
  const _HabitsList({required this.habits, required this.stats});
  final List<Habit> habits;
  final UserStatsView stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = DateUtilsX.today();
    final done = habits.where((h) => h.isCompleteOn(today)).length;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            XpHeader(stats: stats),
            const SizedBox(height: 12),
            _DailySummary(completed: done, total: habits.length),
            const SizedBox(height: 12),
        ...[
          for (final h in habits)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Dismissible(
                key: ValueKey(h.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),
                confirmDismiss: (_) => _confirmDelete(context),
                onDismissed: (_) =>
                    ref.read(habitsProvider.notifier).deleteHabit(h.id),
                child: HabitCard(
                  habit: h,
                  day: today,
                  onToggle: () =>
                      ref.read(habitsProvider.notifier).toggle(h.id),
                  onIncrement: () => ref
                      .read(habitsProvider.notifier)
                      .increment(h.id, delta: 1),
                  onDecrement: () => ref
                      .read(habitsProvider.notifier)
                      .increment(h.id, delta: -1),
                  onTap: () => Navigator.of(context)
                      .pushNamed('/add-habit', arguments: h),
                ),
              ),
            ),
        ],
          ],
        ),
        // Floating "add habit" button — positioned bottom-right.
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton.extended(
            heroTag: 'add_habit_fab',
            onPressed: () => Navigator.of(context).pushNamed('/add-habit'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New habit'),
          ),
        ),
      ],
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text(
            'This permanently removes the habit and all of its history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return res ?? false;
  }
}

class _DailySummary extends StatelessWidget {
  const _DailySummary({required this.completed, required this.total});
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final progress = total == 0 ? 0.0 : completed / total;
    final allDone = completed == total && total > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    allDone ? 'All done! 🎉' : 'Today\u2019s progress',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$completed of $total habits completed',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 5,
                    backgroundColor: cs.primary.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation(cs.primary),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.task_alt_rounded,
                size: 80,
                color: theme.colorScheme.primary.withOpacity(0.6)),
            const SizedBox(height: 16),
            Text('Start your first habit',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              'Small daily actions compound into big results. Add your first habit to get going.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add a habit'),
            ),
          ],
        ),
      ),
    );
  }
}
