/// Compra de gemas pela Play Store. Os produtos precisam existir no Play Console com estes ids.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'store.dart';

const gemPacks = {'gems_20': 20, 'gems_60': 60, 'gems_150': 150, 'gems_400': 400};

class Billing extends ChangeNotifier {
  Billing._();
  static final instance = Billing._();

  Map<String, ProductDetails> products = {};

  Future<void> start(Store store) async {
    if (!Platform.isAndroid) return;
    final iap = InAppPurchase.instance;
    // shortcut: sem servidor validando o recibo; acrescentar validação se houver fraude
    iap.purchaseStream.listen((purchases) async {
      for (final p in purchases) {
        final amount = gemPacks[p.productID];
        if (amount != null && p.status == PurchaseStatus.purchased) {
          store.grantGems(p.purchaseID ?? '${p.productID}-${p.transactionDate}', amount);
        }
        if (p.pendingCompletePurchase) await iap.completePurchase(p);
      }
    }, onError: (Object _) {});
    await refresh();
  }

  Future<void> refresh() async {
    if (!Platform.isAndroid || !await InAppPurchase.instance.isAvailable()) return;
    final found = await InAppPurchase.instance.queryProductDetails(gemPacks.keys.toSet());
    products = {for (final p in found.productDetails) p.id: p};
    notifyListeners();
  }

  void buy(String id) =>
      InAppPurchase.instance.buyConsumable(purchaseParam: PurchaseParam(productDetails: products[id]!));
}
