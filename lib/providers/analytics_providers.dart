import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';
import '../data/models/habit.dart';
import '../domain/streak_engine.dart';
import 'habit_providers.dart';

/// Computed analytics over the user's habits. Used by the (premium) Stats
/// screen for weekly/monthly reports, success rates, heatmap and consistency.
final analyticsProvider = Provider<AnalyticsView>((ref) {
  final habitsValue = ref.watch(habitsProvider);
  final habits = habitsValue.valueOrNull ?? const <Habit>[];
  final engine = const StreakEngine();

  // ── Overall completion rates ─────────────────────────────────────────
  final todayDone = habits.where((h) => h.isCompleteOn(DateUtilsX.today())).length;
  final todayTotal = habits.length;

  final week = DateUtilsX.lastDays(7);
  final month = DateUtilsX.lastDays(30);

  int completedIn(List<DateTime> days) {
    var count = 0;
    for (final h in habits) {
      for (final d in days) {
        if (h.isCompleteOn(d)) count++;
      }
    }
    return count;
  }

  // ── Per-habit success rate ───────────────────────────────────────────
  final perHabit = [
    for (final h in habits)
      HabitAnalytics(
        habit: h,
        currentStreak: engine.currentStreak(h),
        bestStreak: engine.bestStreak(h),
        successRate30d: engine.successRate(h, days: 30),
      ),
  ]..sort((a, b) => b.currentStreak.compareTo(a.currentStreak));

  // ── Heatmap (last 84 days = 12 weeks, GitHub-style) ──────────────────
  final heatmapDays = DateUtilsX.lastDays(84);
  final heatmap = <HeatmapCell>[];
  for (final d in heatmapDays) {
    final eligible = habits.where((h) {
      final created = DateUtilsX.normalize(h.createdAt);
      return !d.isBefore(created);
    }).length;
    final done = habits.where((h) => h.isCompleteOn(d)).length;
    double ratio;
    if (eligible == 0) {
      ratio = 0;
    } else {
      ratio = done / eligible;
    }
    heatmap.add(HeatmapCell(
      day: d,
      doneCount: done,
      eligibleCount: eligible,
      intensity: _ratioToIntensity(ratio),
    ));
  }

  // ── Consistency score: average daily completion over last 30 days ────
  final monthEligible = habits.length * month.length;
  final consistency = monthEligible == 0
      ? 0.0
      : (completedIn(month) / monthEligible).clamp(0.0, 1.0);

  return AnalyticsView(
    todayDone: todayDone,
    todayTotal: todayTotal,
    weekCompleted: completedIn(week),
    weekEligible: habits.length * week.length,
    monthCompleted: completedIn(month),
    monthEligible: monthEligible,
    perHabit: perHabit,
    heatmap: heatmap,
    consistencyScore: consistency,
  );
});

/// Map a 0..1 ratio to a 0..4 heatmap intensity bucket.
int _ratioToIntensity(double r) {
  if (r <= 0) return 0;
  if (r < 0.25) return 1;
  if (r < 0.5) return 2;
  if (r < 1.0) return 3;
  return 4;
}

class AnalyticsView {
  const AnalyticsView({
    required this.todayDone,
    required this.todayTotal,
    required this.weekCompleted,
    required this.weekEligible,
    required this.monthCompleted,
    required this.monthEligible,
    required this.perHabit,
    required this.heatmap,
    required this.consistencyScore,
  });

  final int todayDone;
  final int todayTotal;
  final int weekCompleted;
  final int weekEligible;
  final int monthCompleted;
  final int monthEligible;
  final List<HabitAnalytics> perHabit;
  final List<HeatmapCell> heatmap;

  /// 0..1 — the headline consistency number.
  final double consistencyScore;

  double get weekRate =>
      weekEligible == 0 ? 0 : (weekCompleted / weekEligible).clamp(0.0, 1.0);
  double get monthRate =>
      monthEligible == 0 ? 0 : (monthCompleted / monthEligible).clamp(0.0, 1.0);
}

class HabitAnalytics {
  const HabitAnalytics({
    required this.habit,
    required this.currentStreak,
    required this.bestStreak,
    required this.successRate30d,
  });

  final Habit habit;
  final int currentStreak;
  final int bestStreak;
  final double successRate30d;
}

class HeatmapCell {
  const HeatmapCell({
    required this.day,
    required this.doneCount,
    required this.eligibleCount,
    required this.intensity,
  });

  final DateTime day;
  final int doneCount;
  final int eligibleCount;

  /// 0 (nothing done) … 4 (all done).
  final int intensity;
}
