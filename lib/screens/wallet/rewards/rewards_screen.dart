import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/wallet_service.dart';
import '../../../services/profile_service.dart';
import '../../../services/socket_service.dart';
import '../../../services/product_service.dart';
import '../../../providers/cart_provider.dart';
import '../../../config/api_config.dart';
import '../../../shared/arabic_digits.dart';
import '../gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import '../gift_cards/widgets/gift_card_visual.dart' show GiftCardColors;
import 'widgets/freebie_product_picker_sheet.dart';
import 'widgets/reward_claim_code_sheet.dart';
import 'widgets/reward_details_sheet.dart';
import 'widgets/reward_display_utils.dart';
import '../../../main_widgets/app_toast.dart';
import 'free_product.dart';

class RewardsWalletScreen extends StatefulWidget {
  const RewardsWalletScreen({super.key});

  @override
  State<RewardsWalletScreen> createState() => _RewardsWalletScreenState();
}

class _RewardsWalletScreenState extends State<RewardsWalletScreen> {
  List<Map<String, dynamic>> _myRewards = [];
  List<Map<String, dynamic>> _eligibleRewards = [];
  bool _loading = true;
  bool _showUsed = false;
  String? _businessId;

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('rewards-change', _onRewardsChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('rewards-change', _onRewardsChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onRewardsChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final profile = await ProfileService.getProfile();
      _businessId = profile?['business_id']?.toString();
      if (_businessId != null && _businessId!.isNotEmpty) {
        final results = await Future.wait([
          WalletService.availableRewards(_businessId!),
          WalletService.myEnjoyedRewards(),
        ]);
        if (mounted) {
          setState(() {
            final allAvailable = results[0];
            // free products live on the free-gifts page only
            final rewardsOnly = allAvailable.where((r) => !isFreeProductReward(r)).toList();
            _eligibleRewards = rewardsOnly
                .where(
                  (r) => r['is_eligible'] == true && r['is_available'] == true,
                )
                .toList();
            _myRewards = results[1].where((r) => !isFreeProductReward(r)).toList();
            _loading = false;
          });
        }
      } else {
        final myRewards = await WalletService.myEnjoyedRewards();
        if (mounted) {
          setState(() {
            _myRewards = myRewards.where((r) => !isFreeProductReward(r)).toList();
            _loading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// The products a freebie reward offers. A reward can list several
  /// products — the customer then picks the one that becomes the free item.
  List<FreebieChoice> _freebieChoices(Map<String, dynamic> reward) =>
      freebieChoicesFromReward(reward);

  /// Puts the chosen product into the cart as the free item. Returns false
  /// when the reward has no business, so the caller can fall back to a plain
  /// toast instead of pretending something was added.
  bool _addFreebieChoiceToCart(
    Map<String, dynamic> reward,
    FreebieChoice choice,
  ) {
    final rewardData = reward['reward'] as Map<String, dynamic>?;
    final data = rewardData ?? reward;
    final bizId =
        reward['business_id']?.toString() ?? data['business_id']?.toString();
    if (bizId == null) return false;
    final productName = choice.name.isNotEmpty
        ? choice.name
        : (data['product_name']?.toString() ?? data['name']?.toString() ?? '');
    CartProvider.of(context).add(
      ProductItem(
        id: choice.id,
        name: productName,
        price: choice.price,
        imageUrl: choice.imageUrl,
        stockQuantity: 999,
      ),
      1,
      bizId,
      isFreebie: true,
    );
    return true;
  }

  /// Freebie with more than one product: let the customer choose which one
  /// is added to the cart. A single product keeps the old behaviour.
  Future<void> _handleFreebieReward(Map<String, dynamic> reward) async {
    final choices = _freebieChoices(reward);
    if (choices.isEmpty) return;
    if (choices.length == 1) {
      if (_addFreebieChoiceToCart(reward, choices.first)) {
        _showAddedToCartSnack(_freebieName(reward, choices.first));
        _load();
      }
      return;
    }
    if (!mounted) return;
    await showFreebieProductPicker(
      context,
      products: choices,
      onSelected: (choice) {
        if (_addFreebieChoiceToCart(reward, choice)) {
          _showAddedToCartSnack(_freebieName(reward, choice));
          _load();
        }
      },
    );
  }

  /// The name shown for a picked free product (falls back to the reward's
  /// own product name when the payload carries no product details).
  String _freebieName(Map<String, dynamic> reward, FreebieChoice choice) {
    if (choice.name.isNotEmpty) return choice.name;
    final rewardData = reward['reward'] as Map<String, dynamic>?;
    final data = rewardData ?? reward;
    return data['product_name']?.toString() ?? data['name']?.toString() ?? '';
  }

  void _showAddedToCartSnack(String productName) {
    final t = AppLocalizations.of(context);
    AppToast.snack(
      context,
      SnackBar(
        content: Text(
          t.tr('reward_free_added_to_cart').replaceAll('{name}', productName),
        ),
        backgroundColor: AppColors.successGreen,
        action: SnackBarAction(
          label: t.tr('reward_view_cart'),
          textColor: AppColors.white,
          onPressed: () => Navigator.of(context).pushNamed('/cart'),
        ),
      ),
    );
  }

  Future<void> _enjoyReward(Map<String, dynamic> reward) async {
    final rewardId =
        reward['reward_id']?.toString() ?? reward['id']?.toString();
    if (rewardId == null) return;

    final rewardData = reward['reward'] as Map<String, dynamic>?;
    final data = rewardData ?? reward;
    final isFreebie =
        data['discount_type'] == 'free_product' ||
        data['reward_type'] == 'freebie';
    final isCashback = data['reward_type'] == 'cashback';
    final cashbackValue =
        data['discount_value']?.toString() ?? data['value']?.toString() ?? '0';
    final triggerType = data['trigger_type']?.toString();
    final claimCode =
        reward['claim_code']?.toString() ?? data['claim_code']?.toString();

    // Already enjoyed and still unused (it was taken out of the cart): just put the free product back.
    if (isFreebie && '${reward['status'] ?? ''}' == 'active') {
      await _handleFreebieReward(reward);
      return;
    }

    final enjoyResult = await WalletService.enjoyReward(rewardId);

    if (!mounted) return;
    final t = AppLocalizations.of(context);

    // Instant fulfillment: the server returns `fulfilled` when the value
    // landed in the wallet right away (points credited, voucher minted,
    // cashback credited). Show the concrete result instead of a generic toast.
    final fulfilled = enjoyResult?['fulfilled'] as Map<String, dynamic>?;
    if (fulfilled != null) {
      final fType = fulfilled['type']?.toString();
      if (fType == 'points') {
        final amount = fulfilled['amount']?.toString() ?? '';
        AppToast.snack(
          context,
          SnackBar(
            content: Text(
              t.tr('reward_points_added_toast').replaceAll('{amount}', amount),
            ),
            backgroundColor: AppColors.successGreen,
          ),
        );
        _load();
        return;
      }
      if (fType == 'voucher') {
        final code = fulfilled['code']?.toString() ?? '';
        if (code.isNotEmpty) {
          showRewardClaimCodeSheet(
            context,
            code: code,
            rewardName: rewardDisplayName(data),
            valueText: rewardDisplayValue(data, t),
          );
          _load();
          return;
        }
      }
      // cashback falls through to the snackbar below (kept as-is).
    }

    // A free product goes straight into the cart — for ANY trigger type.
    // (Previously registration-trigger freebies fell into the claim-code
    // branch below, showed a QR sheet, and nothing was ever added.)
    // When the reward offers SEVERAL products the customer picks one first.
    if (isFreebie) {
      await _handleFreebieReward(reward);
      return;
    }

    if (triggerType == 'registration' &&
        claimCode != null &&
        claimCode.isNotEmpty) {
      showRewardClaimCodeSheet(
        context,
        code: claimCode,
        rewardName: rewardDisplayName(data),
        valueText: rewardDisplayValue(data, t),
      );
      _load();
      return;
    }

    AppToast.snack(
      context,
      SnackBar(
        content: Text(
          isCashback
              ? 'تمت إضافة $cashbackValue ${t.tr('wallet_egp')} إلى رصيد الكاش باك!'
              : t.tr('rewards_enjoyed_toast'),
        ),
        backgroundColor: AppColors.successGreen,
      ),
    );
    _load();
  }

  void _showDetails(Map<String, dynamic> reward) {
    showRewardDetailsSheet(
      context,
      reward: reward,
      onEnjoy: () => _enjoyReward(reward),
      onShowClaimCode: (code, rewardName, valueText) =>
          showRewardClaimCodeSheet(
            context,
            code: code,
            rewardName: rewardName,
            valueText: valueText,
          ),
      onAddToCart: () {
        // Several products on the reward → the customer picks the free one.
        _handleFreebieReward(reward);
      },
    );
  }

  /// Earned and still spendable: granted (not enjoyed yet) or active
  /// (enjoyed, applies to the next order). Everything else is history.
  static bool _isOpen(Map<String, dynamic> r) {
    final s = '${r['status'] ?? ''}';
    return s == 'granted' || s == 'active';
  }

  String _d(Object v) => Localizations.localeOf(context).languageCode == 'ar'
      ? toArabicDigits('$v')
      : '$v';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final mine = _myRewards.where(_isOpen).toList();
    final used = _myRewards.where((r) => !_isOpen(r)).toList();
    final availableCount = mine.length + _eligibleRewards.length;

    final sections = <Widget>[];
    if (!_showUsed) {
      if (mine.isNotEmpty) {
        sections.addAll([
          _sectionTitle(isAr ? 'مكافآتك' : 'Your rewards', mine.length),
          for (final r in mine)
            _RewardTicket(
              reward: r,
              onTap: () => _showDetails(r),
              onEnjoy: () => _enjoyReward(r),
            ),
        ]);
      }
      if (_eligibleRewards.isNotEmpty) {
        sections.addAll([
          _sectionTitle(
            isAr ? 'متاحة ليك دلوقتي' : 'Ready to claim',
            _eligibleRewards.length,
          ),
          for (final r in _eligibleRewards)
            _RewardTicket(
              reward: r,
              claimable: true,
              onTap: () => _showDetails(r),
              onEnjoy: () => _enjoyReward(r),
            ),
        ]);
      }
    } else {
      sections.addAll([
        for (final r in used)
          _RewardTicket(reward: r, onTap: () => _showDetails(r)),
      ]);
    }

    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, t.tr('wallet_rewards_title')),
      body: _loading
          ? const SkeletonList(count: 6, leading: 56)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  _Hero(available: availableCount, used: used.length),
                  const SizedBox(height: 16),
                  _Tabs(
                    showUsed: _showUsed,
                    available: availableCount,
                    used: used.length,
                    onChanged: (v) => setState(() => _showUsed = v),
                  ),
                  const SizedBox(height: 8),
                  if (sections.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 50),
                      child: Text(
                        _showUsed
                            ? (isAr ? 'مفيش مكافآت مستخدمة' : 'No used rewards')
                            : (isAr
                                  ? 'لسه مفيش مكافآت، اطلب وهتلاقيها هنا'
                                  : 'No rewards yet — order and they show here'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GiftCardColors.muted),
                      ),
                    ),
                  ...sections,
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String text, int count) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 12),
    child: Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: GiftCardColors.ink,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: GiftCardColors.cream,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            Localizations.localeOf(context).languageCode == 'ar'
                ? '${_d(count)} مكافأة'
                : '$count rewards',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: GiftCardColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

String _digits(BuildContext c, Object v) =>
    Localizations.localeOf(c).languageCode == 'ar'
    ? toArabicDigits('$v')
    : '$v';

class _Hero extends StatelessWidget {
  final int available;
  final int used;
  const _Hero({required this.available, required this.used});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: GiftCardColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'مكافآتك المتاحة' : 'Available rewards',
                  style: const TextStyle(
                    color: GiftCardColors.yellow,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? '${_digits(context, available)} مكافأة'
                      : '$available rewards',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'استمتع بيها في طلبك الجاي · ${_digits(context, used)} مستخدمة'
                      : 'Enjoy them on your next order · $used used',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/pics/rewards.png', width: 78, height: 78),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final bool showUsed;
  final int available;
  final int used;
  final ValueChanged<bool> onChanged;
  const _Tabs({
    required this.showUsed,
    required this.available,
    required this.used,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    Widget tab(String label, int count, bool active, bool value) => Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? GiftCardColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : GiftCardColors.muted,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? GiftCardColors.yellow : GiftCardColors.line,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _digits(context, count),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: GiftCardColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GiftCardColors.line),
      ),
      child: Row(
        children: [
          tab(isAr ? 'متاح' : 'Available', available, !showUsed, false),
          tab(isAr ? 'مستخدم' : 'Used', used, showUsed, true),
        ],
      ),
    );
  }
}

/// One reward as a black card: art, value large, name · store, trigger line,
/// status pill and the action. Used / expired ones go grey with a stamp;
/// 
class _RewardTicket extends StatelessWidget {
  final Map<String, dynamic> reward;
  final bool claimable;
  final VoidCallback onTap;
  final VoidCallback? onEnjoy;
  const _RewardTicket({
    required this.reward,
    required this.onTap,
    this.onEnjoy,
    this.claimable = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final data = (reward['reward'] as Map<String, dynamic>?) ?? reward;
    final status = '${reward['status'] ?? ''}';
    final granted = status == 'granted';
    final active = status == 'active';
    final done = !claimable && !granted && !active;
    final name = rewardDisplayName(data);
    final value = rewardDisplayValue(data, t);
    final store = '${reward['business_name'] ?? data['business_name'] ?? ''}'
        .trim();
    final logo = '${reward['business_logo'] ?? data['business_logo'] ?? ''}'
        .trim();
    final order = '${reward['order_number'] ?? ''}'.trim();
    final subtle = Colors.white.withValues(alpha: 0.6);

    // a won reward that went straight to its place in the wallet
    final deliveredTo = '${reward['delivered_to'] ?? ''}';

    String pill;
    if (claimable || granted) {
      pill = isAr ? 'جاهزة' : 'Ready';
    } else if (active) {
      pill = isAr ? 'مفعّلة' : 'Active';
    } else if (status == 'expired') {
      pill = isAr ? 'منتهية' : 'Expired';
    } else if (deliveredTo.isNotEmpty) {
      pill = isAr ? 'اتضافت' : 'Added';
    } else {
      pill = isAr ? 'مستخدمة' : 'Used';
    }

    String? hint;
    if (deliveredTo == 'points') {
      hint = isAr ? 'اتضافت لرصيد نقاطك في $store' : 'Added to your points at $store';
    } else if (deliveredTo == 'cashback') {
      hint = isAr ? 'اتضاف لرصيد الكاش باك في $store' : 'Added to your cashback at $store';
    } else if (deliveredTo == 'voucher') {
      hint = isAr ? 'هتلاقيها في صفحة القسايم بتاعتك' : 'It is on your vouchers page';
    } else if (active && (data['discount_type'] == 'free_product' || data['reward_type'] == 'freebie')) {
      hint = isAr ? 'منتجك المجاني من $store — ضيفه للسلة في أي وقت لحد ما تستخدمه' : 'Your free product from $store: add it to the cart until you use it';
    } else if (active) {
      hint = isAr
          ? 'هتتطبق تلقائي على طلبك الجاي من $store'
          : 'Applies automatically to your next $store order';
    } else if (order.isNotEmpty) {
      hint = isAr ? 'من طلب #$order' : 'From order #$order';
    }

    final freebie = data['discount_type'] == 'free_product' || data['reward_type'] == 'freebie';
    // an active free product is still waiting: it can go back into the cart as long as it is not used
    final readd = active && freebie;
    final canEnjoy = (claimable || granted || readd) && onEnjoy != null;

    Widget card = Container(
      decoration: BoxDecoration(
        color: done ? const Color(0xFF55554F) : GiftCardColors.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(
            end: -40,
            top: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: GiftCardColors.yellow.withValues(
                  alpha: done ? 0.25 : 1,
                ),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: GiftCardColors.cream,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Image.asset('assets/pics/rewards.png'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            value.isNotEmpty ? value : name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (value.isNotEmpty && name.isNotEmpty) name,
                              if (store.isNotEmpty) store,
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: done
                                  ? subtle
                                  : GiftCardColors.yellow,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (logo.isNotEmpty) ...[
                      CircleAvatar(
                        radius: 11,
                        backgroundColor: Colors.white,
                        backgroundImage: NetworkImage(ApiConfig.assetUrl(logo)),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        hint ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: subtle, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: done
                                  ? const Color(0xFF9A9A92)
                                  : GiftCardColors.orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            pill,
                            style: const TextStyle(
                              color: GiftCardColors.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (canEnjoy) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: onEnjoy,
                      style: ElevatedButton.styleFrom(
                        // The app theme pads buttons 16px top/bottom, which clips the label
                        // inside these fixed-height buttons.
                        padding: EdgeInsets.zero,
                        backgroundColor: GiftCardColors.yellow,
                        foregroundColor: GiftCardColors.ink,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        readd ? (isAr ? 'أضف إلى السلة' : 'Add to cart') : (isAr ? 'استمتع بالمكافأة' : 'Enjoy reward'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (done)
            Positioned.fill(
              child: Center(
                child: Transform.rotate(
                  angle: -0.2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: GiftCardColors.yellow,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      status == 'expired'
                          ? (isAr ? 'منتهية' : 'EXPIRED')
                          : (isAr ? 'تم الاستخدام' : 'USED'),
                      style: const TextStyle(
                        color: GiftCardColors.yellow,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(onTap: onTap, child: card),
    );
  }
}
