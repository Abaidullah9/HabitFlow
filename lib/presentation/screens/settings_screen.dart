import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/auth_providers.dart';
import '../../providers/core_providers.dart';
import '../../providers/premium_providers.dart';
import '../../providers/stats_providers.dart';
import '../widgets/premium_chip.dart';

/// Settings: appearance (theme mode + premium themes), cloud sync & account,
/// streak-freeze budget, about.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final themeVariant = ref.watch(themeVariantProvider);
    final premium = ref.watch(premiumProvider);
    final authUser = ref.watch(currentUserProvider);
    final stats = ref.watch(statsProvider);
    final syncMessage = ref.watch(lastSyncMessageProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // ── Appearance ────────────────────────────────────────────────
          _Section('Appearance'),
          ListTile(
            leading: const Icon(Icons.brightness_6_outlined),
            title: const Text('Theme mode'),
            trailing: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.auto_mode)),
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined)),
              ],
              selected: {themeMode},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).set(s.first),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Accent colour'),
            subtitle: Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final v in ThemeVariant.values)
                  GestureDetector(
                    onTap: () {
                      if (v.isPremium && !premium) {
                        Navigator.pushNamed(context, '/premium');
                        return;
                      }
                      ref.read(themeVariantProvider.notifier).set(v);
                    },
                    child: _ColorDot(
                      color: v.seed,
                      selected: themeVariant == v,
                      locked: v.isPremium && !premium,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),

          // ── Account & Sync ────────────────────────────────────────────
          _Section('Account & cloud sync'),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Premium status'),
            trailing: premium
                ? const Icon(Icons.check_circle, color: AppColors.success)
                : OutlinedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/premium'),
                    child: const Text('Upgrade'),
                  ),
            subtitle: premium
                ? const Text('Premium unlocked')
                : const Text('Free plan'),
          ),
          ListTile(
            leading: Icon(authUser == null
                ? Icons.person_outline
                : Icons.cloud_done_outlined),
            title: Text(authUser == null
                ? 'Sign in with Google'
                : 'Signed in as ${authUser.email.isEmpty ? "user" : authUser.email}'),
            subtitle: Text(authUser == null
                ? 'Required for premium cloud sync.'
                : 'Your habits back up automatically.'),
            trailing: authUser == null
                ? null
                : IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: () =>
                        ref.read(authControllerProvider.notifier).signOut(),
                  ),
            onTap: authUser == null
                ? () => ref
                    .read(authControllerProvider.notifier)
                    .signInWithGoogle()
                : null,
          ),
          if (premium && authUser != null)
            ListTile(
              leading: const Icon(Icons.sync),
              title: const Text('Back up now'),
              subtitle: syncMessage != null ? Text(syncMessage) : null,
              onTap: () => ref
                  .read(syncControllerProvider.notifier)
                  .pushAndSubscribe(),
            ),
          if (premium && authUser != null)
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore from cloud'),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Restore from cloud?'),
                    content: const Text(
                        'This replaces your local habits with the cloud copy.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Restore')),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref
                      .read(syncControllerProvider.notifier)
                      .restoreFromCloud();
                }
              },
            ),
          const Divider(),

          // ── Gamification ──────────────────────────────────────────────
          _Section('Gamification'),
          ListTile(
            leading: const Icon(Icons.emoji_events_outlined),
            title: const Text('Badges'),
            subtitle: Text('${stats.badges.length} earned'),
            onTap: () => Navigator.pushNamed(context, '/badges'),
          ),
          ListTile(
            leading: const Icon(Icons.ac_unit_outlined),
            title: Row(
              children: [
                const Text('Streak freezes'),
                const SizedBox(width: 6),
                if (!premium) const PremiumChip(compact: true),
              ],
            ),
            subtitle: Text(
              premium
                  ? '${stats.freezesRemaining} left this month '
                      '(${stats.freezesUsedThisMonth} used)'
                  : 'Upgrade to Premium for monthly streak freezes.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Row(
              children: [
                const Text('Pomodoro timer'),
                const SizedBox(width: 6),
                if (!premium) const PremiumChip(compact: true),
              ],
            ),
            onTap: () {
              if (!premium) {
                Navigator.pushNamed(context, '/premium');
              } else {
                Navigator.pushNamed(context, '/pomodoro');
              }
            },
          ),
          const Divider(),

          // ── About ─────────────────────────────────────────────────────
          _Section('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('HabitFlow'),
            subtitle: Text('Version 1.0.0 · Freemium MVP'),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notification permissions'),
            subtitle: const Text('Tap to manage reminders'),
            onTap: () {
              // Just re-request; the OS handles "already granted" silently.
              ref.read(notificationServiceProvider).requestPermissions();
            },
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    this.locked = false,
  });

  final Color color;
  final bool selected;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: selected
            ? Border.all(
                color: Theme.of(context).colorScheme.onSurface, width: 3)
            : null,
      ),
      child: locked
          ? const Icon(Icons.lock, size: 16, color: Colors.white70)
          : selected
              ? const Icon(Icons.check, color: Colors.white, size: 18)
              : null,
    );
  }
}
