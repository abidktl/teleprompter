import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'dart:io';

final premiumProvider = StateNotifierProvider<PremiumNotifier, bool>((ref) {
  return PremiumNotifier();
});

class PremiumNotifier extends StateNotifier<bool> {
  PremiumNotifier() : super(false) {
    _init();
  }

  Future<void> _init() async {
    if (kIsWeb) return;
    
    await Purchases.setLogLevel(LogLevel.debug);

    // Placeholder configuration
    late PurchasesConfiguration configuration;
    if (Platform.isAndroid) {
      configuration = PurchasesConfiguration("goog_placeholder_key");
    } else if (Platform.isIOS) {
      configuration = PurchasesConfiguration("apple_placeholder_key");
    } else {
      return;
    }

    await Purchases.configure(configuration);
    
    // Check status on startup
    await _checkStatus();

    // Listen for customer info changes
    Purchases.addCustomerInfoUpdateListener((customerInfo) {
      _updateStatus(customerInfo);
    });
  }

  void _updateStatus(CustomerInfo customerInfo) {
    state = customerInfo.entitlements.active.containsKey("premium") || 
            customerInfo.entitlements.active.containsKey("pro");
  }

  Future<void> _checkStatus() async {
    try {
      CustomerInfo customerInfo = await Purchases.getCustomerInfo();
      _updateStatus(customerInfo);
    } catch (e) {
      // Keep current state if fetch fails, but log it
      debugPrint('Purchases Error: $e');
    }
  }

  Future<bool> purchase(Package package) async {
    try {
      PurchaseResult purchaseResult = await Purchases.purchase(
        PurchaseParams.package(package),
      );
      _updateStatus(purchaseResult.customerInfo);
      return state;
    } catch (e) {
      return false;
    }
  }

  Future<void> restore() async {
    try {
      CustomerInfo customerInfo = await Purchases.restorePurchases();
      _updateStatus(customerInfo);
    } catch (e) {
      // Handle error
    }
  }
}
