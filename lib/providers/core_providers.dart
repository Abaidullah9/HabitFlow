import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../data/services/auth_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/purchase_service.dart';
import '../data/services/sync_service.dart';

// ─────────────────────────────────────────────────────────────────────────
//  Singletons (repos + services)
// ─────────────────────────────────────────────────────────────────────────

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(),
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => StatsRepository(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService.instance,
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(),
);

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(),
);

final purchaseServiceProvider = Provider<PurchaseService>(
  (ref) {
    final service = PurchaseService();
    ref.onDispose(service.dispose);
    return service;
  },
);

// ─────────────────────────────────────────────────────────────────────────
//  Theme
// ─────────────────────────────────────────────────────────────────────────

/// System = 0, Light = 1, Dark = 2. Falls back to system on first launch.
final themeModeProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(ref),
);

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(this._ref) : super(_load(_ref)) {
    _ref.read(settingsRepositoryProvider).setThemeModeIndex(state.index);
  }

  final Ref _ref;

  static ThemeMode _load(Ref ref) {
    final idx = ref.read(settingsRepositoryProvider).themeModeIndex();
    return ThemeMode.values[idx.clamp(0, 2)];
  }

  void set(ThemeMode mode) {
    state = mode;
    _ref.read(settingsRepositoryProvider).setThemeModeIndex(mode.index);
  }
}

/// Premium colour seed.
final themeVariantProvider =
    StateNotifierProvider<ThemeVariantController, ThemeVariant>(
  (ref) => ThemeVariantController(ref),
);

class ThemeVariantController extends StateNotifier<ThemeVariant> {
  ThemeVariantController(this._ref) : super(_ref.read(settingsRepositoryProvider).themeVariant());

  final Ref _ref;

  void set(ThemeVariant v) {
    state = v;
    _ref.read(settingsRepositoryProvider).setThemeVariant(v);
  }
}
