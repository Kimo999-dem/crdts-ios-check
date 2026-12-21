import 'redeem_code_service.dart';
import 'wallet_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../screens/discover/store_detail/store_detail_screen.dart';
import '../screens/offer_details/offer_details_screen.dart';
import '../screens/cart/cart_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/product_details/product_detail_screen.dart';
import '../screens/wallet/cashback/cashback_screen.dart';
import '../screens/wallet/game_gifts/game_gifts_screen.dart';
import '../screens/wallet/gift_cards/gift_cards_screen.dart';
import '../screens/wallet/loyalty_cards/loyalty_cards_screen.dart';
import '../screens/wallet/loyalty_tiers/loyalty_tiers_screen.dart';
import '../screens/wallet/points/points_screen.dart';
import '../screens/wallet/referrals/referrals_screen.dart';
import '../screens/wallet/rewards/rewards_screen.dart';
import '../screens/wallet/vouchers/vouchers_screen.dart';
import 'offer_service.dart';
import 'product_service.dart';
import 'store_service.dart';

/// Where a notification leads. Most open the customer's own page for the thing the
/// notification is about (their points, their gift cards...); an offer or a product
/// opens that offer or product; everything else opens the store that sent it.
enum NotificationDestination {
  points,
  tiers,
  cashback,
  vouchers,
  rewards,
  giftCards,
  gameGifts,
  orders,
  referrals,
  loyaltyCards,
  offer,
  product,
  store,
  cart,

  /// A voucher a store announced: the customer's vouchers when they hold it, else the store.
  announcedVoucher,
}

/// The destination for a notification type, as the server names it.
NotificationDestination destinationForType(String? type) {
  switch ((type ?? '').trim().toLowerCase()) {
    case 'points':
    case 'points_earned':
      return NotificationDestination.points;
    case 'tier_reached':
    case 'loyalty_tier':
      return NotificationDestination.tiers;
    case 'cashback':
      return NotificationDestination.cashback;
    case 'voucher':
    case 'create_voucher':
      return NotificationDestination.vouchers;
    case 'new_voucher':
      return NotificationDestination.announcedVoucher;
    case 'partner_reward':
      return NotificationDestination.vouchers;
    case 'reward':
    case 'create_reward':
    case 'unredeemed_reward':
    case 'signup_reward':
    case 'review_reward':
    case 'challenge':
      return NotificationDestination.rewards;
    case 'gift_card':
      return NotificationDestination.giftCards;
    case 'free_product':
    case 'free_game':
    case 'game_prize':
    case 'game_won':
      return NotificationDestination.gameGifts;
    case 'order':
    case 'new_order':
    case 'order_status':
      return NotificationDestination.orders;
    case 'cart_recovery':
      return NotificationDestination.cart;
    case 'referral':
      return NotificationDestination.referrals;
    case 'loyalty_card':
      return NotificationDestination.loyaltyCards;
    case 'offer':
    case 'new_offer':
    case 'create_offer':
    case 'update_offer':
      return NotificationDestination.offer;
    case 'product':
    case 'new_product':
    case 'create_product':
    case 'update_product':
      return NotificationDestination.product;
    default:
      return NotificationDestination.store;
  }
}

/// The ids a notification carries: the inbox row's `data` (a map, or JSON text from the
/// local cache) merged over the flat keys a push message brings.
Map<String, dynamic> notificationData(Map<String, dynamic> raw) {
  final out = <String, dynamic>{};
  for (final k in const [
    'offer_id',
    'product_id',
    'voucher_id',
    'reward_id',
    'gift_card_id',
    'order_id',
  ]) {
    if (raw[k] != null) out[k] = raw[k];
  }
  // a push from a store campaign says what it is about as entity_type + entity_id
  final entity = raw['entity_type']?.toString() ?? '';
  if (entity.isNotEmpty && (raw['entity_id']?.toString() ?? '').isNotEmpty) {
    out['${entity}_id'] ??= raw['entity_id'];
  }
  if (raw['kind'] != null) out['kind'] = raw['kind'];
  final d = raw['data'];
  if (d is Map) {
    out.addAll(Map<String, dynamic>.from(d));
  } else if (d is String && d.isNotEmpty) {
    try {
      final parsed = jsonDecode(d);
      if (parsed is Map) out.addAll(Map<String, dynamic>.from(parsed));
    } catch (_) {}
  }
  return out;
}

/// Opens what a notification is about. Returns false when there was nothing to open, so
/// the caller can fall back to the inbox. An offer or product that cannot be found (it
/// was deleted, or the notification is old) opens its store instead.
Future<bool> openNotificationTarget(
  NavigatorState nav, {
  required String? type,
  required Map<String, dynamic> raw,
}) async {
  final data = notificationData(raw);
  final businessId = (raw['business_id'] ?? '').toString();
  final dest = destinationForType(type);

  // A store's checkout asked for a balance code: go to the home, where the code sits in a card.
  if (type == 'redeem_code') {
    nav.popUntil((r) => r.isFirst);
    RedeemCodeService.refresh();
    return true;
  }

  // A campaign with its own web link and nothing in the app to show opens that link.
  final link = (raw['link_url'] ?? '').toString();
  if (type == 'store_broadcast' && link.startsWith('http')) {
    return launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  }

  Future<void> push(Widget screen) =>
      nav.push(MaterialPageRoute(builder: (_) => screen));

  Future<bool> openStore() async {
    if (businessId.isEmpty) return false;
    try {
      final store = await StoreService.fetchById(businessId);
      await push(StoreDetailScreen(store: store));
      return true;
    } catch (_) {
      return false;
    }
  }

  switch (dest) {
    case NotificationDestination.points:
      await push(const PointsScreen());
      return true;
    case NotificationDestination.tiers:
      await push(const LoyaltyTiersScreen());
      return true;
    case NotificationDestination.cashback:
      await push(const CashbackScreen());
      return true;
    case NotificationDestination.vouchers:
      // a partner's gift product waits with the free gifts
      await push(data['kind'] == 'gift' ? const GameGiftsScreen() : const VouchersScreen());
      return true;
    case NotificationDestination.announcedVoucher:
      final voucherId = data['voucher_id']?.toString() ?? '';
      final held = voucherId.isNotEmpty &&
          (await WalletService.vouchers()).any((v) => '${v['id']}' == voucherId);
      if (held) {
        await push(const VouchersScreen());
        return true;
      }
      return openStore();
    case NotificationDestination.rewards:
      await push(const RewardsWalletScreen());
      return true;
    case NotificationDestination.cart:
      await push(const CartScreen());
      return true;
    case NotificationDestination.giftCards:
      await push(const GiftCardsScreen());
      return true;
    case NotificationDestination.gameGifts:
      await push(const GameGiftsScreen());
      return true;
    case NotificationDestination.orders:
      await push(const OrdersScreen());
      return true;
    case NotificationDestination.referrals:
      await push(const ReferralsScreen());
      return true;
    case NotificationDestination.loyaltyCards:
      await push(const LoyaltyCardsScreen());
      return true;
    case NotificationDestination.offer:
      final offerId = data['offer_id']?.toString() ?? '';
      if (offerId.isNotEmpty && businessId.isNotEmpty) {
        try {
          final offers = await OfferService.fetchByBusiness(businessId);
          final offer = offers.firstWhere((o) => o.id == offerId);
          await push(OfferDetailsScreen(offer: offer, businessId: businessId));
          return true;
        } catch (_) {}
      }
      return openStore();
    case NotificationDestination.product:
      final productId = data['product_id']?.toString() ?? '';
      if (productId.isNotEmpty && businessId.isNotEmpty) {
        try {
          final products = await ProductService.fetchProducts(businessId);
          final product = products.firstWhere((p) => p.id == productId);
          await push(
            ProductDetailScreen(product: product, businessId: businessId),
          );
          return true;
        } catch (_) {}
      }
      return openStore();
    case NotificationDestination.store:
      return openStore();
  }
}
