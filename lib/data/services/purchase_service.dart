import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/app_constants.dart';

/// The state of the user's premium entitlement, derived from purchase events.
enum EntitlementStatus { unknown, notEntitled, entitled }

/// A flattened view of the latest purchase state, for the UI to consume.
class PurchaseState {
  const PurchaseState({
    this.status = EntitlementStatus.unknown,
    this.productId,
    this.error,
    this.products = const <ProductDetails>[],
  });

  final EntitlementStatus status;
  final String? productId;
  final String? error;
  final List<ProductDetails> products;

  bool get isPremium => status == EntitlementStatus.entitled;
  bool get isLoading => status == EntitlementStatus.unknown;

  PurchaseState copyWith({
    EntitlementStatus? status,
    String? productId,
    String? error,
    List<ProductDetails>? products,
  }) =>
      PurchaseState(
        status: status ?? this.status,
        productId: productId ?? this.productId,
        error: error,
        products: products ?? this.products,
      );

  static const initial = PurchaseState();
}

/// Wraps the [InAppPurchase] plugin into a clean, observable service.
///
/// Product ids come from [PurchaseProductIds]. On every verified purchase (or
/// restore) the entitlement is published via [state]. Callers can also call
/// [buy] / [restorePurchases].
///
/// **Note:** the plugin only works on physical devices / emulators with Play
/// billing wired up. On desktop & web it's a no-op, which is why the service
/// is written to fail open (no crash) rather than throw.
class PurchaseService {
  PurchaseService() {
    _init();
  }

  final InAppPurchase _iap = InAppPurchase.instance;
  late final StreamSubscription<List<PurchaseDetails>> _sub;
  final StreamController<PurchaseState> _stateController =
      StreamController<PurchaseState>.broadcast();

  Stream<PurchaseState> get state => _stateController.stream;
  PurchaseState _current = PurchaseState.initial;
  PurchaseState get current => _current;

  /// Set this to inject a persistent cache (the SettingsRepository does so).
  /// Called when entitlement is confirmed so the UI can render offline too.
  void Function(bool active, String productId)? onEntitlementChanged;

  Future<void> _init() async {
    _sub = _iap.purchaseStream.listen(_onPurchases, onError: (e) {
      _emit(_current.copyWith(
        error: e.toString(),
        status: EntitlementStatus.notEntitled,
      ));
    });

    final available = await _iap.isAvailable();
    if (!available) {
      debugPrint('IAP not available on this platform.');
      _emit(_current.copyWith(status: EntitlementStatus.notEntitled));
      return;
    }

    final response =
        await _iap.queryProductDetails(PurchaseProductIds.all.toSet());
    if (response.error != null) {
      _emit(_current.copyWith(
        error: response.error!.message,
        status: EntitlementStatus.notEntitled,
      ));
      return;
    }
    _emit(_current.copyWith(products: response.productDetails.toList()));
  }

  /// Kicks off a purchase flow for the given product.
  Future<void> buy(String productId) async {
    final product = _current.products
        .firstWhere((p) => p.id == productId, orElse: () => _fallback(productId));
    final params = PurchaseParam(productDetails: product);
    if (productId == PurchaseProductIds.monthlyPremium) {
      await _iap.buyNonConsumable(purchaseParam: params);
    } else {
      await _iap.buyNonConsumable(purchaseParam: params);
    }
  }

  Future<void> restorePurchases() => _iap.restorePurchases();

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final p in purchases) {
      _handlePurchase(p);
    }
  }

  Future<void> _handlePurchase(PurchaseDetails p) async {
    switch (p.status) {
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        if (p.pendingCompletePurchase) {
          await _iap.completePurchase(p);
        }
        final entitled = PurchaseProductIds.all.contains(p.productID);
        if (entitled) {
          onEntitlementChanged?.call(true, p.productID);
          _emit(PurchaseState(
            status: EntitlementStatus.entitled,
            productId: p.productID,
            products: _current.products,
          ));
        }
        break;
      case PurchaseStatus.error:
        _emit(_current.copyWith(
          status: EntitlementStatus.notEntitled,
          error: p.error?.message ?? 'Purchase failed.',
        ));
        break;
      case PurchaseStatus.canceled:
        _emit(_current.copyWith(
          status: EntitlementStatus.notEntitled,
          error: 'Purchase cancelled.',
        ));
        break;
      case PurchaseStatus.pending:
        // Awaiting user action in the Play UI; nothing to do yet.
        break;
    }
  }

  void _emit(PurchaseState s) {
    _current = s;
    _stateController.add(s);
  }

  /// Build a synthetic ProductDetails when the store hasn't loaded (e.g. on
  /// desktop). Lets the UI flow run end-to-end in test/dev mode.
  ProductDetails _fallback(String id) {
    return _FallbackProduct(id);
  }

  void dispose() {
    _sub.cancel();
    _stateController.close();
  }
}

/// A trivial [ProductDetails] used when the real store catalog hasn't loaded
/// (desktop, web, or before the query returns). Only the id matters for the
/// purchase attempt; the platform will reject it gracefully if unsupported.
class _FallbackProduct extends ProductDetails {
  _FallbackProduct(String id)
      : super(
          id: id,
          title: id == PurchaseProductIds.monthlyPremium
              ? 'HabitFlow Premium (Monthly)'
              : 'HabitFlow Premium (Lifetime)',
          description: 'Unlock all premium features.',
          price: '\$0.00',
          rawPrice: 0,
          currencyCode: 'USD',
        );
}
