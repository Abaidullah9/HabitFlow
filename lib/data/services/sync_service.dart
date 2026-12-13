import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../core/enums.dart';
import '../../data/models/habit.dart';
import '../../data/models/user_stats.dart';

/// Cloud sync layer for premium users. Backs up habits + stats to Firestore
/// keyed by the Firebase uid, and can restore or subscribe to them in real time.
///
/// Firestore is optional: every method is wrapped in try/catch so that a
/// missing connection (or a user who never signed in) just produces a `false`
/// result and the app keeps working locally.
class SyncService {
  SyncService();

  FirebaseFirestore get _fs => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _habitsCol(String uid) =>
      _fs.collection('users').doc(uid).collection('habits');

  DocumentReference<Map<String, dynamic>> _statsDoc(String uid) =>
      _fs.collection('users').doc(uid).collection('meta').doc('stats');

  // ── Backup ────────────────────────────────────────────────────────────

  /// Pushes all habits + stats up to the cloud. Returns false on any error.
  Future<bool> backup({
    required String uid,
    required List<Habit> habits,
    required UserStats stats,
  }) async {
    try {
      final batch = _fs.batch();
      // Wipe + rewrite is simplest & idempotent for a small habit set.
      final existing = await _habitsCol(uid).get();
      for (final doc in existing.docs) {
        batch.delete(doc.reference);
      }
      for (final h in habits) {
        batch.set(_habitsCol(uid).doc(h.id), habitToMap(h));
      }
      batch.set(_statsDoc(uid), statsToMap(stats), SetOptions(merge: true));
      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('Sync backup failed: $e');
      return false;
    }
  }

  // ── Restore ───────────────────────────────────────────────────────────

  Future<({List<Habit> habits, UserStats? stats})> restore({
    required String uid,
  }) async {
    try {
      final snap = await _habitsCol(uid).get();
      final habits = <Habit>[];
      for (final doc in snap.docs) {
        final h = habitFromMap(doc.id, doc.data());
        if (h != null) habits.add(h);
      }
      UserStats? stats;
      final statsSnap = await _statsDoc(uid).get();
      if (statsSnap.exists) {
        stats = statsFromMap(statsSnap.data()!);
      }
      return (habits: habits, stats: stats);
    } catch (e) {
      debugPrint('Sync restore failed: $e');
      return (habits: <Habit>[], stats: null);
    }
  }

  // ── Real-time subscription ────────────────────────────────────────────

  /// Stream of habit changes on the cloud (for cross-device live sync).
  Stream<List<Habit>> watchHabits(String uid) {
    return _habitsCol(uid).snapshots().map((snap) {
      return snap.docs
          .map((d) => habitFromMap(d.id, d.data()))
          .whereType<Habit>()
          .toList();
    });
  }

  // ── (De)serialisation ─────────────────────────────────────────────────

  static Map<String, dynamic> habitToMap(Habit h) => {
        'id': h.id,
        'title': h.title,
        'type': h.type.index,
        'category': h.category.index,
        'targetCount': h.targetCount,
        'unit': h.unit,
        'iconCodePoint': h.iconCodePoint,
        'colorValue': h.colorValue,
        'createdAt': h.createdAt.toIso8601String(),
        'reminderTimes': h.reminderTimes
            .map((t) => {'hour': t.hour, 'minute': t.minute})
            .toList(),
        'completionHistory': h.completionHistory,
        'streakFreezeDates': h.streakFreezeDates.toList(),
        'archived': h.archived,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  static Habit? habitFromMap(String id, Map<String, dynamic> m) {
    try {
      return Habit(
        id: id,
        title: m['title'] as String,
        type: HabitType.values[m['type'] as int],
        category: HabitCategory.values[m['category'] as int],
        targetCount: m['targetCount'] as int?,
        unit: m['unit'] as String?,
        iconCodePoint: m['iconCodePoint'] as int?,
        colorValue: m['colorValue'] as int?,
        createdAt: DateTime.parse(m['createdAt'] as String),
        reminderTimes: ((m['reminderTimes'] as List?) ?? const [])
            .map((r) => ReminderTime(
                  hour: (r as Map)['hour'] as int,
                  minute: r['minute'] as int,
                ))
            .toList(),
        completionHistory: ((m['completionHistory'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k.toString(), v as int)),
        streakFreezeDates:
            ((m['streakFreezeDates'] as List?) ?? const []).cast<String>().toSet(),
        archived: m['archived'] as bool? ?? false,
      );
    } catch (e) {
      debugPrint('habitFromMap failed for $id: $e');
      return null;
    }
  }

  static Map<String, dynamic> statsToMap(UserStats s) => {
        'totalXp': s.totalXp,
        'badges': s.badges,
        'streakFreezesUsedByMonth': s.streakFreezesUsedByMonth,
        'lastResetCheck': s.lastResetCheck,
      };

  static UserStats statsFromMap(Map<String, dynamic> m) => UserStats(
        totalXp: m['totalXp'] as int? ?? 0,
        badges: ((m['badges'] as List?) ?? const []).cast<String>().toList(),
        streakFreezesUsedByMonth:
            ((m['streakFreezesUsedByMonth'] as Map?) ?? const {})
                .map((k, v) => MapEntry(k.toString(), v as int)),
        lastResetCheck: m['lastResetCheck'] as String?,
      );
}
