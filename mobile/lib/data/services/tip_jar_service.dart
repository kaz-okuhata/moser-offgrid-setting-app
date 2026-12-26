import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class TipTier {
  const TipTier({
    required this.id,
    required this.defaultUsdPrice,
    required this.storePrice,
  });

  final String id;
  final String defaultUsdPrice;
  final String? storePrice;

  String get displayPrice => storePrice ?? defaultUsdPrice;
}

enum TipPurchaseOutcome {
  purchased,
  cancelled,
  pending,
  notAvailable,
  error,
}

class TipJarService {
  static const _channel = MethodChannel('offgrid/tipjar');

  static const String coffeeId = 'offgrid_tip_coffee';
  static const String lunchId = 'offgrid_tip_lunch';
  static const String patronId = 'offgrid_tip_patron';

  static const List<TipTier> defaultTiers = [
    TipTier(id: coffeeId, defaultUsdPrice: r'$2.99', storePrice: null),
    TipTier(id: lunchId, defaultUsdPrice: r'$7.99', storePrice: null),
    TipTier(id: patronId, defaultUsdPrice: r'$14.99', storePrice: null),
  ];

  // Enabled on iOS (StoreKit 2) only; Android Google Play edition stays 100% non-monetized (no BILLING permission).
  bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<({List<TipTier> tiers, bool storeLoaded})> loadTiers() async {
    if (!isSupportedPlatform) {
      return (tiers: defaultTiers, storeLoaded: false);
    }
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'fetchProducts',
        {'ids': defaultTiers.map((t) => t.id).toList()},
      );
      if (raw == null || raw.isEmpty) {
        return (tiers: defaultTiers, storeLoaded: false);
      }
      final byId = <String, String>{};
      for (final item in raw) {
        if (item is Map) {
          final id = item['id']?.toString();
          final price = item['displayPrice']?.toString();
          if (id != null && price != null && price.isNotEmpty) {
            byId[id] = price;
          }
        }
      }
      final merged = defaultTiers
          .map(
            (t) => TipTier(
              id: t.id,
              defaultUsdPrice: t.defaultUsdPrice,
              storePrice: byId[t.id],
            ),
          )
          .toList();
      return (tiers: merged, storeLoaded: byId.isNotEmpty);
    } catch (_) {
      return (tiers: defaultTiers, storeLoaded: false);
    }
  }

  Future<TipPurchaseOutcome> purchase(String productId) async {
    if (!isSupportedPlatform) {
      return TipPurchaseOutcome.notAvailable;
    }
    try {
      final res = await _channel.invokeMethod<String>(
        'purchase',
        {'id': productId},
      );
      switch (res) {
        case 'purchased':
          return TipPurchaseOutcome.purchased;
        case 'cancelled':
          return TipPurchaseOutcome.cancelled;
        case 'pending':
          return TipPurchaseOutcome.pending;
        case 'not_found':
          return TipPurchaseOutcome.notAvailable;
        default:
          return TipPurchaseOutcome.error;
      }
    } catch (_) {
      return TipPurchaseOutcome.error;
    }
  }
}
