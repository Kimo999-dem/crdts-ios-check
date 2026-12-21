import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/themes/themes.dart';
import '../../config/api_config.dart';
import '../../services/product_service.dart';
import '../../services/referral_service.dart';
import '../../services/store_service.dart';
import '../../services/branch_service.dart';
import '../../providers/cart_provider.dart';
import '../../services/socket_service.dart';
import '../../shared/arabic_digits.dart';
import '../discover/store_detail/widgets/store_reward_card.dart';
import '../../main_widgets/app_toast.dart';

/// Full-screen product detail page — app bar on the leading side, big artwork
/// with an overlapping white card, a cream offers box, a cream wallet action
/// and a black buy button pinned at the bottom.
class ProductDetailScreen extends StatefulWidget {
  final ProductItem product;
  final String businessId;
  final PointsSettingsItem? pointsSettings;
  final int? initialQuantity;

  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.businessId,
    this.pointsSettings,
    this.initialQuantity,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late int _qty;
  StoreItem? _store;
  List<Map<String, dynamic>> _branches = [];
  bool _branchesLoading = true;
  String? _productId;
  bool _allowReferral = false;

  /// كود العميل نفسه للمنتج ده (مش كود المنتج): الرابط https://crdts.app/ref/<الكود>
  /// بيقول مين اللي شارك، فصاحبه لما يسجّل من خلاله الهدية بتروح للعميل ده.
  String _productReferralCode = '';

  @override
  void initState() {
    super.initState();
    _qty = widget.initialQuantity ?? 1;
    _productId = widget.product.id;
    _allowReferral = widget.product.allowReferral;
    _loadMyReferralCode();
    _loadStore();
    _loadBranches();
    SocketService.connect();
    SocketService.socket.on('products-change', _onProductsChange);
  }

  void _onProductsChange(dynamic data) async {
    final bizId = (data is Map && data['businessId'] != null)
        ? data['businessId'].toString()
        : null;
    if (bizId != null && bizId != widget.businessId) return;
    try {
      final products = await ProductService.fetchProducts(widget.businessId);
      if (!mounted) return;
      final updated = products.firstWhere(
        (p) => p.id == _productId,
        orElse: () => widget.product,
      );
      if (mounted && updated.allowReferral != _allowReferral) {
        setState(() => _allowReferral = updated.allowReferral);
      }
      if (_allowReferral && _productReferralCode.isEmpty) _loadMyReferralCode();
    } catch (_) {}
  }

  Future<void> _loadMyReferralCode() async {
    if (!_allowReferral) return;
    final code = await ReferralService.myProductCode(widget.product.id);
    if (code != null && mounted && code != _productReferralCode) {
      setState(() => _productReferralCode = code);
    }
  }

  @override
  void dispose() {
    SocketService.socket.off('products-change', _onProductsChange);
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _loadStore() async {
    try {
      final s = await StoreService.fetchById(widget.businessId);
      if (mounted) setState(() => _store = s);
    } catch (_) {}
  }

  Future<void> _loadBranches() async {
    final b = await BranchService.fetchForBusiness(widget.businessId);
    if (mounted) {
      setState(() {
        _branches = b;
        _branchesLoading = false;
      });
    }
  }

  bool get _outOfStock => widget.product.stockQuantity <= 0;

  int get _pointsEarned {
    final pps = widget.pointsSettings?.pointsPerCurrency ?? 0;
    if (pps <= 0) return 0;
    return (widget.product.discountedPrice / pps).round();
  }

  double get _lineTotal => widget.product.discountedPrice * _qty;

  String _name() {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final p = widget.product;
    return isAr && p.nameAr != null && p.nameAr!.isNotEmpty
        ? p.nameAr!
        : p.name;
  }

  void _buy() {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);
    final already = cart.productItems.any(
      (i) => i.product.id == widget.product.id && !i.isFreebie,
    );
    if (already) {
      cart.updateQuantity(widget.product.id, _qty);
    } else {
      final ok = cart.add(widget.product, _qty, widget.businessId);
      if (!ok) {
        AppToast.snack(
          context,
          SnackBar(
            content: Text(t.tr('cart_different_store')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    Navigator.of(context).pushNamed('/cart');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final egp = t.tr('wallet_egp');
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        child: Column(
          children: [
            _appBar(t, isAr),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _art(),
                  Transform.translate(
                    offset: const Offset(0, -28),
                    child: Column(
                      children: [
                        _infoCard(t, egp),
                        const SizedBox(height: 16),
                        if (_pointsEarned > 0) ...[
                          _pointsCard(t),
                          const SizedBox(height: 12),
                        ],
                        if (_branches.isNotEmpty || _branchesLoading) ...[
                          _branchesCard(t),
                          const SizedBox(height: 12),
                        ],
                        _howToUseCard(t),
                        const SizedBox(height: 12),
                        if (_allowReferral) ...[
                          _referralCard(t),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _bottomBar(t, egp),
          ],
        ),
      ),
    );
  }

  Widget _appBar(AppLocalizations t, bool isAr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Icon(
              isAr ? Icons.arrow_forward : Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.tr('product_details_title'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _art() {
    final p = widget.product;
    final image = p.imageUrl;
    final hasImage = image != null && image.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 260,
          width: double.infinity,
          child: hasImage
              ? Image.network(
                  ApiConfig.assetUrl(image),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _artFallback(),
                )
              : _artFallback(),
        ),
      ),
    );
  }

  Widget _artFallback() {
    return Container(
      color: kBrandYellow.withValues(alpha: 0.16),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 56,
        color: AppColors.accent,
      ),
    );
  }

  Widget _infoCard(AppLocalizations t, String egp) {
    final p = widget.product;
    final logo = _store?.logoUrl;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- store identity ----
            Row(
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: (logo != null && logo.isNotEmpty)
                        ? Image.network(
                            ApiConfig.assetUrl(logo),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _storeFallback(),
                          )
                        : _storeFallback(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _store?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _name(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 6),
            _priceLine(t, egp),
            const SizedBox(height: 16),
            _quantityRow(t),
            const SizedBox(height: 12),
            Text(
              _outOfStock
                  ? t.tr('product_out_of_stock')
                  : t
                        .tr('product_stock')
                        .replaceAll(
                          '{count}',
                          localizeNumber(context, p.stockQuantity),
                        ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textHint),
            ),
          ],
        ),
      ),
    );
  }

  Widget _storeFallback() {
    return Container(
      color: AppColors.backgroundLight,
      alignment: Alignment.center,
      child: const Icon(Icons.storefront, size: 18, color: AppColors.textHint),
    );
  }

  Widget _priceLine(AppLocalizations t, String egp) {
    final p = widget.product;
    final price = localizeNumber(context, p.discountedPrice.round());
    if (!p.hasOffer) {
      return Text(
        '$price $egp',
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      );
    }
    final old = localizeNumber(context, p.price.round());
    return Row(
      children: [
        Text(
          '$old $egp',
          style: const TextStyle(
            fontSize: 13,
            decoration: TextDecoration.lineThrough,
            color: AppColors.textHint,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$price $egp',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.redDark,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.redDark,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '-${p.discountPercent}%',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _quantityRow(AppLocalizations t) {
    return Row(
      children: [
        Text(
          t.tr('product_quantity_label'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        _qtyBtn(Icons.add, () {
          if (_outOfStock) return;
          setState(() => _qty++);
        }),
        SizedBox(
          width: 44,
          child: Text(
            localizeNumber(context, _qty),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        _qtyBtn(Icons.remove, () {
          if (_qty <= 1) return;
          setState(() => _qty--);
        }),
      ],
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    final enabled = icon == Icons.add ? !_outOfStock : _qty > 1;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? Colors.black : const Color(0xFFE5E7EB),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? Colors.white : AppColors.textHint,
        ),
      ),
    );
  }

  Widget _pointsCard(AppLocalizations t) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: kBrandYellow,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Image.asset(
                'assets/pics/coin.png',
                width: 14,
                height: 14,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                t
                    .tr('product_earn_note')
                    .replaceAll(
                      '{points}',
                      localizeNumber(context, _pointsEarned * _qty),
                    ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _branchesCard(AppLocalizations t) {
    if (_branchesLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 90,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      );
    }
    if (_branches.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.tr('product_available_branches'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ..._branches.map(_branchRow),
          ],
        ),
      ),
    );
  }

  Widget _branchRow(Map<String, dynamic> b) {
    final name = (b['name'] ?? b['branch_name'] ?? '').toString();
    final address = (b['address'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 18,
            color: AppColors.accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    address,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _howToUseCard(AppLocalizations t) {
    final store = _store?.name ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.tr('product_how_to_use'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _stepRow('1', t.tr('product_step1').replaceAll('{store}', store)),
            const SizedBox(height: 10),
            _stepRow('2', t.tr('product_step2')),
          ],
        ),
      ),
    );
  }

  Widget _stepRow(String n, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: kBrandYellowSoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            n,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: kBrandYellowInk,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  /// مربع الإحالات: يظهر فقط إذا كان المنتج مفعلاً للإحالة من الأدمن
  /// (allow_referral). تصميمه بطاقة برتقالية خفيفة، الصورة على الشمال وكبيرة،
  /// مع كود الإحالة وزر المشاركة.
  Widget _referralCard(AppLocalizations t) {
    final hasCode = _productReferralCode.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.orangeLight,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.bannerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // الصورة على الشمال وكبيرة، والنص على يمينها.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/pics/ehalat.png',
                    width: 70,
                    height: 70,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.tr('product_referral_title'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.tr('product_referral_subtitle'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // مربع الكود + زر النسخ
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.inputBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasCode
                          ? _productReferralCode
                          : t.tr('product_referral_code_label'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: hasCode
                            ? AppColors.textPrimary
                            : AppColors.textHint,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: hasCode
                        ? () async {
                            await Clipboard.setData(
                              ClipboardData(text: _productReferralCode),
                            );
                            if (!mounted) return;
                            AppToast.snack(
                              context,
                              SnackBar(
                                content: Text(t.tr('reward_claim_copied')),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: hasCode
                            ? AppColors.accent
                            : const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        t.tr('product_referral_copy'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: hasCode ? Colors.white : AppColors.textHint,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // زر المشاركة
            SizedBox(
              width: double.infinity,
              height: 52,
              child: GestureDetector(
                onTap: () => _shareReferral(t),
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasCode ? AppColors.accent : const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.share_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.tr('product_referral_share_btn'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareReferral(AppLocalizations t) async {
    // المشاركة بتتسجّل، والباك إند بيرجّع كود العميل نفسه للمنتج ده.
    final returned = await ReferralService.recordProductShare(widget.product.id);
    final code = returned ?? _productReferralCode;
    if (code.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? 'سجّل دخولك الأول عشان تاخد رابطك وتكسب لما أصحابك ينضموا.'
                  : 'Sign in first to get your link and earn when friends join.',
            ),
          ),
        );
      }
      return;
    }
    if (code != _productReferralCode && mounted) {
      setState(() => _productReferralCode = code);
    }
    final link = 'https://crdts.app/ref/$code';
    await SharePlus.instance.share(
      ShareParams(
        text:
            '${t.tr('product_referral_title')}\n${t.tr('product_referral_subtitle')}\n\n${widget.product.name}\nكود الإحالة: $code\n$link',
        subject: t.tr('product_referral_title'),
      ),
    );
  }

  Widget _bottomBar(AppLocalizations t, String egp) {
    final total = localizeNumber(context, _lineTotal.round());
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: kPageBackground,
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: _outOfStock ? null : _buy,
        child: Container(
          width: double.infinity,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _outOfStock ? const Color(0xFFE5E7EB) : Colors.black,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _outOfStock
                ? t.tr('product_out_of_stock')
                : t
                      .tr('store_buy_now_total')
                      .replaceAll('{total}', '$total $egp'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _outOfStock ? AppColors.textHint : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
