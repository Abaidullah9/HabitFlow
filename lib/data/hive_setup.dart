import 'package:hive_ce_flutter/hive_flutter.dart';

import '../core/app_constants.dart';
import '../data/models/user_stats.dart';
import 'adapters/type_adapters.dart';

/// Opens all Hive boxes the app needs. Call once from `main()` before
/// `runApp`. Safe to call multiple times within a single process lifetime —
/// Hive itself returns the already-open box.
Future<void> initHive() async {
  await Hive.initFlutter();
  registerAdapters();
  await Future.wait([
    Hive.openBox<dynamic>(AppConstants.habitsBox),
    Hive.openBox<UserStats>(AppConstants.statsBox),
    Hive.openBox<dynamic>(AppConstants.settingsBox),
  ]);
}

/// Convenience accessors for the open boxes.
Box<dynamic> get habitsBox => Hive.box<dynamic>(AppConstants.habitsBox);
Box<UserStats> get statsBox => Hive.box<UserStats>(AppConstants.statsBox);
Box<dynamic> get settingsBox =>
    Hive.box<dynamic>(AppConstants.settingsBox);
