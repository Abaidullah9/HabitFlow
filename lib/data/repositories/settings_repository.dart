import 'package:hive_ce/hive.dart';

import '../../core/theme/app_colors.dart';
import '../hive_setup.dart';

/// Tiny typed wrapper over the settings box. Stores theme choice, theme mode
/// (light/dark/system), and the locally-cached premium entitlement.
///
/// Premium *entitlement* is also validated server-side by the IAP plugin; this
/// cache is just so the UI can render instantly on cold start.
class SettingsRepository {
  SettingsRepository();

  Box<dynamic> get _box => settingsBox;

  // ── Theme ─────────────────────────────────────────────────────────────

  ThemeVariant themeVariant() {
    final raw = _box.get('theme_variant') as String?;
    return ThemeVariant.values.firstWhere(
      (v) => v.name == raw,
      orElse: () => ThemeVariant.indigo,
    );
  }

  Future<void> setThemeVariant(ThemeVariant v) =>
      _box.put('theme_variant', v.name);

  /// `0` system, `1` light, `2` dark.
  int themeModeIndex() => (_box.get('theme_mode') as int?) ?? 0;
  Future<void> setThemeModeIndex(int i) => _box.put('theme_mode', i);

  // ── Premium entitlement cache ─────────────────────────────────────────

  bool isPremiumActive() => (_box.get('premium_active') as bool?) ?? false;
  Future<void> setPremiumActive(bool active) =>
      _box.put('premium_active', active);

  String? premiumProductId() => _box.get('premium_product_id') as String?;
  Future<void> setPremiumProductId(String? id) =>
      _box.put('premium_product_id', id);

  DateTime? premiumSince() => _box.get('premium_since') as DateTime?;
  Future<void> setPremiumSince(DateTime? since) =>
      _box.put('premium_since', since);

  // ── Onboarding ────────────────────────────────────────────────────────

  bool onboardingDone() => (_box.get('onboarding_done') as bool?) ?? false;
  Future<void> setOnboardingDone(bool done) =>
      _box.put('onboarding_done', done);
}
