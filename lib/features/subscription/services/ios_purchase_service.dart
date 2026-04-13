import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Сервис покупок через App Store (StoreKit).
/// Используется только на iOS. На Android/Web — YooKassa.
class IosPurchaseService {
  static const String monthlyId = 'kalorii_monthly';
  static const String yearlyId = 'kalorii_yearly';
  static const Set<String> _productIds = {monthlyId, yearlyId};

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  List<ProductDetails> products = [];
  bool isAvailable = false;

  /// Callback при успешной покупке
  Future<void> Function()? onPurchaseSuccess;

  Future<void> init() async {
    isAvailable = await _iap.isAvailable();
    if (!isAvailable) return;

    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (error) {
        if (kDebugMode) print('IAP stream error: $error');
      },
    );

    await _loadProducts();
  }

  Future<void> _loadProducts() async {
    final response = await _iap.queryProductDetails(_productIds);
    if (response.notFoundIDs.isNotEmpty && kDebugMode) {
      print('Products not found: ${response.notFoundIDs}');
    }
    products = response.productDetails;
  }

  Future<void> buyMonthly() async {
    final product = products.firstWhere(
      (p) => p.id == monthlyId,
      orElse: () => throw Exception('Месячная подписка недоступна'),
    );
    final param = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<void> buyYearly() async {
    final product = products.firstWhere(
      (p) => p.id == yearlyId,
      orElse: () => throw Exception('Годовая подписка недоступна'),
    );
    final param = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _verifyAndComplete(purchase);
          break;
        case PurchaseStatus.error:
          if (kDebugMode) print('Purchase error: ${purchase.error}');
          _iap.completePurchase(purchase);
          break;
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.canceled:
          _iap.completePurchase(purchase);
          break;
      }
    }
  }

  Future<void> _verifyAndComplete(PurchaseDetails purchase) async {
    // TODO: Verify receipt with backend (api/routes/apple_receipt.py)
    // For now, trust the purchase status from StoreKit
    await onPurchaseSuccess?.call();
    await _iap.completePurchase(purchase);
  }

  void dispose() {
    _subscription?.cancel();
  }
}
