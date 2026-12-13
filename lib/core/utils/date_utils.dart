import 'package:intl/intl.dart';

/// Date helpers used across the tracking + streak logic.
///
/// All comparisons are normalised to *date-only* (no time component), because
/// a habit "day" is a calendar day, not a 24-hour rolling window. We use a
/// normalised [DateTime] (truncated to midnight) instead of a `String` key for
/// type safety, then format to a stable key only when persisting to Hive.
class DateUtilsX {
  DateUtilsX._();

  /// Truncates a [DateTime] to midnight (drops hours/minutes/...).
  static DateTime normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Today, truncated to midnight.
  static DateTime today() => normalize(DateTime.now());

  /// Stable string key for Hive maps: `yyyy-MM-dd`.
  static String key(DateTime d) =>
      DateFormat('yyyy-MM-dd').format(normalize(d));

  /// Parse a key produced by [key]. Returns `null` on bad input.
  static DateTime? parseKey(String? k) {
    if (k == null || k.isEmpty) return null;
    try {
      return DateFormat('yyyy-MM-dd').parseStrict(k);
    } catch (_) {
      return null;
    }
  }

  /// The number of days between [a] and [b] (exclusive of time).
  /// Positive when [b] is after [a].
  static int daysBetween(DateTime a, DateTime b) {
    final nA = normalize(a);
    final nB = normalize(b);
    return nB.difference(nA).inDays;
  }

  /// Whether [d] is today.
  static bool isToday(DateTime d) => daysBetween(d, DateTime.now()) == 0;

  /// Whether [d] is yesterday relative to now.
  static bool isYesterday(DateTime d) => daysBetween(d, DateTime.now()) == -1;

  /// Inclusive list of the last [n] days, oldest-first, ending today.
  static List<DateTime> lastDays(int n, {DateTime? anchor}) {
    final end = normalize(anchor ?? DateTime.now());
    return List.generate(n, (i) => end.subtract(Duration(days: n - 1 - i)));
  }

  /// Inclusive list of every day in the same month as [anchor].
  static List<DateTime> daysInMonth(DateTime anchor) {
    final first = DateTime(anchor.year, anchor.month, 1);
    final last = DateTime(anchor.year, anchor.month + 1, 0);
    final n = last.day; // day-of-month of the last day == length of month
    return List.generate(n, (i) => first.add(Duration(days: i)));
  }

  /// Format a date for human display.
  static String format(DateTime d, {String pattern = 'MMM d, y'}) =>
      DateFormat(pattern).format(d);

  /// "Mon", "Tue"… short weekday label.
  static String weekdayShort(DateTime d) => DateFormat('EEE').format(d);

  /// Pretty month + year label, e.g. "June 2026".
  static String monthYear(DateTime d) => DateFormat('MMMM y').format(d);
}
