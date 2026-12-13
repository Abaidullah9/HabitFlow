import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/analytics_providers.dart';
import '../../providers/premium_providers.dart';
import '../widgets/heatmap_grid.dart';
import '../widgets/premium_chip.dart';

/// Overall analytics: weekly/monthly reports, success rate, heatmap,
/// consistency score. Premium features are gated.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(premiumProvider);
    final analytics = ref.watch(analyticsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Consistency score headline
          _HeroScore(score: analytics.consistencyScore),
          const SizedBox(height: 16),

          // Period comparison
          Row(
            children: [
              Expanded(
                child: _PeriodCard(
                  label: 'This week',
                  completed: analytics.weekCompleted,
                  total: analytics.weekEligible,
                  rate: analytics.weekRate,
                  color: AppColors.info,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PeriodCard(
                  label: 'Last 30 days',
                  completed: analytics.monthCompleted,
                  total: analytics.monthEligible,
                  rate: analytics.monthRate,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Heatmap (premium)
          _Gated(
            premium: premium,
            label: 'Heatmap',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Last 12 weeks',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                HeatmapGrid(cells: analytics.heatmap),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Per-habit breakdown
          Text('Per habit',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (analytics.perHabit.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No habits yet.')),
            )
          else
            for (final h in analytics.perHabit)
              _HabitBreakdownTile(data: h),
        ],
      ),
    );
  }
}

class _HeroScore extends StatelessWidget {
  const _HeroScore({required this.score});
  final double score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final pct = (score * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: score,
                    strokeWidth: 7,
                    backgroundColor: cs.primary.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation(cs.primary),
                  ),
                  Text('$pct%',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w900)),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Consistency score',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    _message(pct),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _message(int pct) {
    if (pct >= 80) return 'Outstanding — you\u2019re on fire! 🔥';
    if (pct >= 60) return 'Great momentum. Keep it up!';
    if (pct >= 40) return 'Building up. Stay consistent.';
    if (pct >= 20) return 'Just getting started.';
    return 'Time to build a streak.';
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.label,
    required this.completed,
    required this.total,
    required this.rate,
    required this.color,
  });

  final String label;
  final int completed;
  final int total;
  final double rate;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            Text('${(rate * 100).round()}%',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text('$completed / $total',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _HabitBreakdownTile extends StatelessWidget {
  const _HabitBreakdownTile({required this.data});
  final HabitAnalytics data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        title: Text(data.habit.title,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Icon(Icons.local_fire_department_rounded,
                  size: 16, color: theme.colorScheme.primary),
              const SizedBox(width: 3),
              Text('Current ${data.currentStreak}'),
              const SizedBox(width: 12),
              Text('Best ${data.bestStreak}',
                  style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant)),
              const Spacer(),
              Text(
                '${(data.successRate30d * 100).round()}% success',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps a premium-only block in a tappable lock overlay when not premium.
class _Gated extends StatelessWidget {
  const _Gated({
    required this.premium,
    required this.label,
    required this.child,
  });

  final bool premium;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (premium) return child;
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/premium'),
      child: Stack(
        children: [
          Opacity(opacity: 0.25, child: child),
          Positioned.fill(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 28),
                  const SizedBox(height: 6),
                  const PremiumChip(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
