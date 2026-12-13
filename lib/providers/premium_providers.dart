import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/settings_repository.dart';
import '../data/services/purchase_service.dart';
import 'core_providers.dart';

/// The premium entitlement. Sources, in priority order:
///   1. The live IAP stream (when a purchase just landed).
///   2. The locally-cached flag in settings (for instant cold-start UI).
final premiumProvider = StateNotifierProvider<PremiumController, bool>(
  (ref) => PremiumController(ref),
);

class PremiumController extends StateNotifier<bool> {
  PremiumController(this._ref) : super(false) {
    // Seed from local cache so the UI renders correctly on cold start.
    state = _settings.isPremiumActive();

    // Wire up the purchase service: whenever IAP confirms an entitlement,
    // persist it locally and update our state.
    final purchase = _ref.read(purchaseServiceProvider);
    purchase.onEntitlementChanged = _onEntitlementChanged;
    _sub = purchase.state.listen(_onPurchaseState);
  }

  final Ref _ref;
  late final StreamSubscription<PurchaseState> _sub;

  SettingsRepository get _settings => _ref.read(settingsRepositoryProvider);

  void _onEntitlementChanged(bool active, String? productId) {
    state = active;
    _settings.setPremiumActive(active);
    _settings.setPremiumProductId(active ? productId : null);
    _settings.setPremiumSince(active ? DateTime.now() : null);
  }

  void _onPurchaseState(PurchaseState s) {
    // Only a confirmed positive signal flips entitlement on. Errors and
    // cancels never revoke a previously valid entitlement.
    if (s.isPremium && s.productId != null) {
      _onEntitlementChanged(true, s.productId!);
    }
  }

  /// Re-affirm an entitlement (used after cloud restore).
  void setPremium(bool active, {String? productId}) =>
      _onEntitlementChanged(active, productId ?? _settings.premiumProductId());

  Future<void> buy(String productId) =>
      _ref.read(purchaseServiceProvider).buy(productId);

  Future<void> restore() =>
      _ref.read(purchaseServiceProvider).restorePurchases();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Convenience: the IAP product catalog + current purchase status, as a stream.
final purchaseStateProvider = StreamProvider<PurchaseState>(
  (ref) => ref.watch(purchaseServiceProvider).state,
);
