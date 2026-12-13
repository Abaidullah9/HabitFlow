/// App-wide constants for HabitFlow.
///
/// Centralising magic strings / numbers here keeps the rest of the codebase
/// declarative and easy to audit. The [PurchaseProductIds] in particular must
/// stay in lock-step with the products configured in the Google Play Console.
class AppConstants {
  AppConstants._();

  /// Display name shown in [MaterialApp.title].
  static const String appName = 'HabitFlow';

  /// Hive box names. Declared once so repositories and the bootstrap routine
  /// never drift apart.
  static const String habitsBox = 'habits_v1';
  static const String statsBox = 'stats_v1';
  static const String settingsBox = 'settings_v1';

  /// Local settings keys (stored inside [settingsBox]).
  static const String prefThemeMode = 'theme_mode';
  static const String prefThemeVariant = 'theme_variant';
  static const String prefPremiumActive = 'premium_active';
  static const String prefPremiumProductId = 'premium_product_id';
  static const String prefPremiumSince = 'premium_since';
  static const String prefOnboardingDone = 'onboarding_done';

  /// XP curve tuning. The levelling engine (see [XpEngine]) uses these.
  static const int baseXpPerLevel = 100;
  static const double xpGrowthFactor = 1.35;
  /// XP awarded for completing a habit for the day.
  static const int xpPerCompletion = 25;

  /// Premium streak-freeze allowance: one free freeze per calendar month.
  static const int streakFreezesPerMonth = 1;

  /// Default Pomodoro durations (minutes).
  static const int pomodoroFocusMinutes = 25;
  static const int pomodoroShortBreakMinutes = 5;
  static const int pomodoroLongBreakMinutes = 15;
}

/// Product identifiers registered in the Google Play Console for IAP.
///
/// These are the exact SKU strings the [InAppPurchase] plugin stream delivers.
/// **Configure matching products in the Play Console before going live.**
class PurchaseProductIds {
  PurchaseProductIds._();

  /// Recurring monthly subscription that unlocks the full premium tier.
  static const String monthlyPremium = 'habitflow_premium_monthly';

  /// One-time, non-consumable lifetime unlock.
  static const String lifetimePremium = 'habitflow_premium_lifetime';

  static const List<String> all = [monthlyPremium, lifetimePremium];
}
