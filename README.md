# HabitFlow

A clean, minimal habit tracker with a **freemium** model — fully offline by default, with optional premium cloud sync, advanced analytics, gamification, themes, and productivity tools via in-app purchase.

Built with **Flutter + Riverpod + Hive CE**, following clean architecture (presentation → domain → data).

---

## ✨ Features

### 🟢 Free tier (MVP)
- **Habit management** — add/edit/delete habits with title, type, and category
  - **Yes/No** habits (done / not done)
  - **Counter** habits (e.g. 8 glasses of water) with daily target + unit
- **Tracking** — daily checklist, current streak, best streak, monthly calendar view (done / missed / frozen days)
- **Notifications** — one daily local reminder per habit
- **Storage** — Hive CE local database, **100% offline**

### 🔵 Premium tier (in-app purchase)
- **Cloud sync** — Google Sign-in (Firebase Auth) + Firestore backup & restore + real-time sync
- **Advanced analytics** — weekly/monthly reports, success rate, GitHub-style heatmap, consistency score
- **Productivity tools** — multiple reminders per habit, Pomodoro timer (25/5/15) with focus mode
- **Customization** — Material 3 dark/light themes + premium accent colours
- **Gamification** — XP system, levels, badges, **monthly streak freeze** (1/month)

---

## 🏗️ Architecture

```
lib/
├── core/                  # Constants, theme, enums, date utils
│   ├── theme/             # Material 3 theme (light/dark/seeded)
│   └── utils/
├── data/                  # DATA LAYER
│   ├── models/            # Plain Dart models (Habit, UserStats)
│   ├── adapters/          # Hive type adapters
│   ├── repositories/      # Habit / Stats / Settings repositories
│   └── services/          # Notifications, Auth, Sync, Purchase
├── domain/                # DOMAIN LAYER (pure logic)
│   ├── streak_engine.dart # Streak + success-rate math
│   ├── xp_engine.dart     # XP → level curve
│   └── badge_engine.dart  # Badge catalogue + award logic
├── providers/             # Riverpod providers (state management)
└── presentation/          # PRESENTATION LAYER
    ├── navigation/        # Bottom-nav shell
    ├── screens/           # Home, Add/Edit, Stats, Calendar, Premium, Settings, Pomodoro, Badges
    └── widgets/           # Reusable cards, chips, heatmap, XP header
```

**State management:** Riverpod (`StateNotifierProvider` for controllers, `Provider` for derived views).

---

## 💳 In-App Purchase

Two products, configured via SKU strings in `lib/core/app_constants.dart`:

| Product ID | Type | Notes |
|---|---|---|
| `habitflow_premium_monthly` | Subscription | Recurring monthly |
| `habitflow_premium_lifetime` | Non-consumable | One-time unlock |

> **Before publishing:** create matching products in the Google Play Console. Until then, the purchase flow runs in test mode gracefully (the IAP plugin is a no-op on desktop/web).

Entitlement is cached locally (instant UI on cold start) and validated via the live IAP stream.

---

## 🔥 Firebase (optional, premium only)

The included `google-services.json` targets project **`myhabitstracker-5d166`** (package `com.myhabitstracker.app`). Firebase is used **only** for premium cloud sync:
- **Firebase Auth** — Google Sign-in
- **Cloud Firestore** — habits + stats backup/restore + real-time watch

If Firebase is unreachable, the app continues to work fully offline. Firestore path: `users/{uid}/habits/{habitId}` + `users/{uid}/meta/stats`.

---

## 🚀 Getting started

```bash
flutter pub get
flutter run
```

**Requirements:**
- Flutter 3.x stable (built on 3.41)
- Android minSdk 23 (for Firebase Auth / Google Sign-in)
- Java 17 + core library desugaring enabled (for `flutter_local_notifications`)

The debug APK builds cleanly:
```bash
flutter build apk --debug
```

---

## ⚙️ Business logic

- **Daily reset** — habits are day-keyed (`yyyy-MM-dd`); the checklist naturally resets each midnight
- **Streak** — counts consecutive completed days; "today" only counts once done
- **Streak freeze** (premium) — a missed day can be frozen so the streak bridges over; 1 free freeze per calendar month
- **XP** — +25 XP per completion, +5 for creating a habit; level curve grows ×1.35 per level
- **Calendar** — shows history with done / missed / frozen markers

---

## 📦 Key packages

`hive_ce` · `flutter_riverpod` · `flutter_local_notifications` · `in_app_purchase` · `firebase_core` · `firebase_auth` · `cloud_firestore` · `google_sign_in` · `flutter_animate` · `intl`

---

Built as a startup-ready MVP, ready to publish on Google Play with a freemium monetization model.
