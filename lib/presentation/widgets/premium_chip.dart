import 'package:flutter/material.dart';

/// Small "PRO" pill used to label premium features/rows.
class PremiumChip extends StatelessWidget {
  const PremiumChip({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(compact ? 5 : 7),
      ),
      child: Text(
        compact ? 'PRO' : 'PREMIUM',
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w900,
          letterSpacing: compact ? 0.5 : 1,
        ),
      ),
    );
  }
}

/// A row that, when tapped while not premium, routes to the paywall instead
/// of performing its action. Callers pass [enabled] = premium flag.
class PremiumGatedTap extends StatelessWidget {
  const PremiumGatedTap({
    super.key,
    required this.enabled,
    required this.onTap,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : () => _showPaywall(context),
      child: child,
    );
  }

  void _showPaywall(BuildContext context) {
    Navigator.of(context).pushNamed('/premium');
  }
}
