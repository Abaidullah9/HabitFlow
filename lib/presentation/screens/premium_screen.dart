import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/app_constants.dart';
import '../../providers/premium_providers.dart';
import '../widgets/premium_chip.dart';

/// The paywall / premium upsell screen.
class PremiumScreen extends ConsumerWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(premiumProvider);
    final purchaseState = ref.watch(purchaseStateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('HabitFlow Premium')),
      body: purchaseState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Body(
          premium: premium,
          products: const [],
          error: e.toString(),
        ),
        data: (state) => _Body(
          premium: premium,
          products: state.products,
          error: state.error,
          onBuy: (id) => _onBuy(context, ref, id),
          onRestore: () => ref.read(premiumProvider.notifier).restore(),
        ),
      ),
    );
  }

  Future<void> _onBuy(BuildContext context, WidgetRef ref, String id) async {
    await ref.read(premiumProvider.notifier).buy(id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Processing purchase…')),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.premium,
    required this.products,
    this.error,
    this.onBuy,
    this.onRestore,
  });

  final bool premium;
  final List<ProductDetails> products;
  final String? error;
  final void Function(String id)? onBuy;
  final Future<void> Function()? onRestore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (premium) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.workspace_premium_rounded,
                  size: 88, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              const Text('You\u2019re Premium! 🎉',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                'All features are unlocked. Thank you for supporting HabitFlow.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    final monthly = _find(products, PurchaseProductIds.monthlyPremium);
    final lifetime = _find(products, PurchaseProductIds.lifetimePremium);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _Hero(),
        const SizedBox(height: 24),
        Text('Everything in Premium',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        const _FeatureList(),
        const SizedBox(height: 24),
        if (monthly != null)
          _PlanCard(
            title: 'Monthly',
            subtitle: 'Billed every month. Cancel anytime.',
            price: monthly.price,
            badge: null,
            onTap: () => onBuy?.call(monthly.id),
          ),
        if (lifetime != null) ...[
          const SizedBox(height: 12),
          _PlanCard(
            title: 'Lifetime',
            subtitle: 'One payment, forever.',
            price: lifetime.price,
            badge: 'Best value',
            highlighted: true,
            onTap: () => onBuy?.call(lifetime.id),
          ),
        ],
        const SizedBox(height: 16),
        TextButton(
          onPressed: onRestore,
          child: const Text('Restore purchases'),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Payments are processed by Google Play. Test mode is used until the '
          'products are published in your Play Console.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  ProductDetails? _find(List<ProductDetails> list, String id) {
    for (final p in list) {
      if (p.id == id) return p;
    }
    return null;
  }
}

class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.tertiary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.workspace_premium_rounded,
              size: 56, color: Colors.white),
          const SizedBox(height: 8),
          Text('Unlock HabitFlow Premium',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              )),
          const SizedBox(height: 4),
          const Text(
            'Cloud sync, advanced analytics, themes, gamification & more.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _FeatureList extends StatelessWidget {
  const _FeatureList();

  static const _items = [
    ('Cloud Sync', 'Back up & sync across devices via Google sign-in.'),
    ('Advanced Analytics', 'Heatmap, success rate & consistency score.'),
    ('Productivity Tools', 'Multiple reminders, Pomodoro timer & focus mode.'),
    ('Themes', 'Dark mode + premium colour themes.'),
    ('Customization', 'Custom habit colours & icons.'),
    ('Gamification', 'XP, levels, badges & monthly streak freeze.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (final (title, desc) in _items)
              ListTile(
                leading: Icon(Icons.check_circle_rounded,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(desc),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.subtitle,
    required this.price,
    this.badge,
    this.highlighted = false,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? badge;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: highlighted
            ? BorderSide(color: theme.colorScheme.primary, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(title,
                            style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800)),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          const PremiumChip(compact: true),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(price,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }
}
