import 'package:flutter/material.dart';

/// Central palette for HabitFlow.
///
/// Colour is derived from a single seed ([seed]) so that the whole Material 3
/// [ColorScheme] feels coherent. Premium "themes" (see [ThemeVariant]) simply
/// swap the seed — no bespoke per-screen colour math required.
class AppColors {
  AppColors._();

  /// Indigo-ish indigo. Calm, productive, modern — the free-tier default.
  static const Color seed = Color(0xFF4F6BED);

  // ── Semantic / feedback colours shared across themes ──────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  /// Heatmap intensity ramp, used by the premium calendar view. Index 0 is an
  /// empty day; 4 is a fully-completed day.
  static const List<Color> heatmapRamp = [
    Color(0xFFE5E7EB), // 0 – nothing done
    Color(0xFFBFDBFE), // 1
    Color(0xFF60A5FA), // 2
    Color(0xFF2563EB), // 3
    Color(0xFF1E3A8A), // 4 – everything done
  ];

  /// Heatmap ramp tuned for dark surfaces.
  static const List<Color> heatmapRampDark = [
    Color(0xFF1F2937),
    Color(0xFF1E3A8A),
    Color(0xFF2563EB),
    Color(0xFF60A5FA),
    Color(0xFF93C5FD),
  ];
}

/// A premium theme is just a different seed colour. Keeping the model this
/// small lets the UI re-theme instantly without per-widget branches.
enum ThemeVariant {
  /// Free-tier default (indigo). Available to everyone.
  indigo('Indigo', Color(0xFF4F6BED)),
  /// Premium — mint / teal accent.
  mint('Mint', Color(0xFF10B981)),
  /// Premium — sunset coral.
  coral('Coral', Color(0xFFF97316)),
  /// Premium — deep purple.
  violet('Violet', Color(0xFF8B5CF6)),
  /// Premium — rose pink.
  rose('Rose', Color(0xFFEC4899));

  const ThemeVariant(this.label, this.seed);
  final String label;
  final Color seed;

  /// Whether selecting this variant requires a premium upgrade.
  bool get isPremium => this != ThemeVariant.indigo;
}
