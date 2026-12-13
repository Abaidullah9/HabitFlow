import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/habit_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../data/services/auth_service.dart';
import '../data/services/sync_service.dart';
import '../data/models/habit.dart';
import 'core_providers.dart';
import 'habit_providers.dart';
import 'premium_providers.dart';
import 'stats_providers.dart';

/// The current Firebase user, streamed from Auth.
final authUserProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges,
);

/// A friendly snapshot of the auth state for the UI (null = signed out).
final currentUserProvider = Provider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).currentUser,
);

/// Orchestrates sign-in / out, including triggering a cloud backup after
/// sign-in and a restore-merge.
final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>(
  (ref) => AuthController(ref),
);

class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  Future<AuthResult> signInWithGoogle() async {
    final res = await _ref.read(authServiceProvider).signInWithGoogle();
    if (res is AuthSuccess) {
      // Only premium users are entitled to sync. Free users can still sign in
      // (useful for future features) but we don't push data to the cloud.
      if (_ref.read(premiumProvider)) {
        await _ref.read(syncControllerProvider.notifier).pushAndSubscribe();
      }
    }
    return res;
  }

  Future<AuthResult> signInAnonymously() =>
      _ref.read(authServiceProvider).signInAnonymously();

  Future<void> signOut() async {
    await _ref.read(authServiceProvider).signOut();
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  Sync controller
// ─────────────────────────────────────────────────────────────────────────

/// The live stream of habits coming *from* the cloud, if subscribed.
final cloudHabitsProvider = StateProvider<List<Habit>?>((ref) => null);

/// Last sync result message, surfaced in Settings.
final lastSyncMessageProvider = StateProvider<String?>((ref) => null);

final syncControllerProvider =
    StateNotifierProvider<SyncController, AsyncValue<void>>(
  (ref) => SyncController(ref),
);

class SyncController extends StateNotifier<AsyncValue<void>> {
  SyncController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;
  StreamSubscription<List<Habit>>? _sub;

  SyncService get _sync => _ref.read(syncServiceProvider);
  HabitRepository get _habitRepo => _ref.read(habitRepositoryProvider);
  StatsRepository get _statsRepo => _ref.read(statsRepositoryProvider);

  /// Backs everything up to the cloud and starts listening for changes.
  Future<void> pushAndSubscribe() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      _message('Sign in to enable cloud sync.');
      return;
    }
    state = const AsyncValue.loading();
    try {
      final ok = await _sync.backup(
        uid: user.uid,
        habits: _habitRepo.allIncludingArchived(),
        stats: _statsRepo.load(),
      );
      _message(ok ? 'Cloud backup complete.' : 'Backup failed.');
      _subscribe(user.uid);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      _message('Backup failed: $e');
    }
  }

  /// Overwrites local data with the cloud copy. Asks the user to confirm in UI.
  Future<void> restoreFromCloud() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) {
      _message('Sign in to restore.');
      return;
    }
    state = const AsyncValue.loading();
    try {
      final result = await _sync.restore(uid: user.uid);
      await _habitRepo.replaceAll(result.habits);
      if (result.stats != null) {
        _statsRepo.load()
          ..totalXp = result.stats!.totalXp
          ..badges = result.stats!.badges;
      }
      _ref.read(habitsProvider.notifier).refresh();
      _ref.invalidate(statsProvider);
      _message('Restored ${result.habits.length} habits from cloud.');
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      _message('Restore failed: $e');
    }
  }

  void _subscribe(String uid) {
    _sub?.cancel();
    _sub = _sync.watchHabits(uid).listen((habits) {
      _ref.read(cloudHabitsProvider.notifier).state = habits;
    });
  }

  void _message(String m) =>
      _ref.read(lastSyncMessageProvider.notifier).state = m;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
