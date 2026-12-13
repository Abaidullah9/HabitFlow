import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/analytics_providers.dart';

/// GitHub-style heatmap of completion intensity over the last N weeks.
class HeatmapGrid extends StatelessWidget {
  const HeatmapGrid({super.key, required this.cells});

  /// Ordered oldest-first; rendered in 7-row columns (one per week).
  final List<HeatmapCell> cells;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ramp = isDark ? AppColors.heatmapRampDark : AppColors.heatmapRamp;
    const cellSize = 14.0;
    const gap = 3.0;

    // Group into weeks of 7 (Sun-first column alignment not strictly needed
    // here since we just render oldest→newest left-to-right).
    final weeks = <List<HeatmapCell>>[];
    for (var i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, (i + 7).clamp(0, cells.length)));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true, // newest on the right, anchored
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final week in weeks)
            Padding(
              padding: const EdgeInsets.only(right: gap),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final cell in week)
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: Tooltip(
                        message:
                            '${DateUtilsX.format(cell.day)}: ${cell.doneCount}'
                            '/${cell.eligibleCount} done',
                        child: Container(
                          width: cellSize,
                          height: cellSize,
                          decoration: BoxDecoration(
                            color: ramp[cell.intensity.clamp(0, 4)],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
