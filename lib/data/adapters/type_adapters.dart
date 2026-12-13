import 'package:hive_ce/hive.dart';

import '../../core/enums.dart';
import '../models/habit.dart';
import '../models/user_stats.dart';

/// Registers every Hive type adapter the app uses.
///
/// Adapters are registered exactly once at bootstrap; calling this twice is a
/// no-op (Hive throws otherwise), which is why we guard with a flag.
bool _adaptersRegistered = false;

void registerAdapters() {
  if (_adaptersRegistered) return;
  Hive.registerAdapter(HabitAdapter());
  Hive.registerAdapter(ReminderTimeAdapter());
  Hive.registerAdapter(UserStatsAdapter());
  _adaptersRegistered = true;
}

// ─────────────────────────────────────────────────────────────────────────
//  Habit
// ─────────────────────────────────────────────────────────────────────────

class HabitAdapter extends TypeAdapter<Habit> {
  @override
  final int typeId = 1;

  @override
  Habit read(BinaryReader reader) {
    final numFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numFields; i++) reader.readByte(): reader.read(),
    };

    // Backwards-compat: fields are all optional except the core ones.
    return Habit(
      id: fields[0] as String,
      title: fields[1] as String,
      type: HabitType.values[fields[2] as int],
      category: HabitCategory.values[fields[3] as int],
      targetCount: fields[4] as int?,
      unit: fields[5] as String?,
      iconCodePoint: fields[6] as int?,
      colorValue: fields[7] as int?,
      createdAt: fields[8] as DateTime,
      reminderTimes:
          (fields[9] as List?)?.cast<ReminderTime>() ?? const <ReminderTime>[],
      completionHistory: _readIntMap(fields[10]),
      streakFreezeDates:
          (fields[11] as List?)?.cast<String>().toSet() ?? <String>{},
      archived: fields[12] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, Habit obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.type.index)
      ..writeByte(3)
      ..write(obj.category.index)
      ..writeByte(4)
      ..write(obj.targetCount)
      ..writeByte(5)
      ..write(obj.unit)
      ..writeByte(6)
      ..write(obj.iconCodePoint)
      ..writeByte(7)
      ..write(obj.colorValue)
      ..writeByte(8)
      ..write(obj.createdAt)
      ..writeByte(9)
      ..write(obj.reminderTimes)
      ..writeByte(10)
      ..write(obj.completionHistory)
      ..writeByte(11)
      ..write(obj.streakFreezeDates.toList())
      ..writeByte(12)
      ..write(obj.archived);
  }

  Map<String, int> _readIntMap(dynamic raw) {
    if (raw is Map) return raw.map((k, v) => MapEntry(k.toString(), v as int));
    return <String, int>{};
  }
}

class ReminderTimeAdapter extends TypeAdapter<ReminderTime> {
  @override
  final int typeId = 2;

  @override
  ReminderTime read(BinaryReader reader) {
    final numFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numFields; i++) reader.readByte(): reader.read(),
    };
    return ReminderTime(
      hour: fields[0] as int? ?? 9,
      minute: fields[1] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, ReminderTime obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.hour)
      ..writeByte(1)
      ..write(obj.minute);
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  UserStats
// ─────────────────────────────────────────────────────────────────────────

class UserStatsAdapter extends TypeAdapter<UserStats> {
  @override
  final int typeId = 3;

  @override
  UserStats read(BinaryReader reader) {
    final numFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numFields; i++) reader.readByte(): reader.read(),
    };
    final freezesRaw = fields[2];
    return UserStats(
      totalXp: fields[0] as int? ?? 0,
      badges:
          (fields[1] as List?)?.cast<String>() ?? const <String>[],
      streakFreezesUsedByMonth: freezesRaw is Map
          ? freezesRaw.map((k, v) => MapEntry(k.toString(), v as int))
          : <String, int>{},
      lastResetCheck: fields[3] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, UserStats obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.totalXp)
      ..writeByte(1)
      ..write(obj.badges)
      ..writeByte(2)
      ..write(obj.streakFreezesUsedByMonth)
      ..writeByte(3)
      ..write(obj.lastResetCheck);
  }
}
