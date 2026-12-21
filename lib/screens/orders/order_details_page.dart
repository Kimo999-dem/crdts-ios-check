import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../config/api_config.dart';
import '../../l10n/app_localizations.dart';
import '../../services/branch_service.dart';
import '../../services/order_service.dart';

/// Order details as a full page (it used to be a bottom sheet).
///
/// The layout follows the owner's design file «تفاصيل الطلب • Full Page»:
/// a dark status card with the lock artwork, the QR card, the store row, the
/// points/cashback pair, the products, the account summary, the payment row and
/// one black button back to the orders list.
class OrderDetailsPage extends StatelessWidget {
  final CustomerOrderItem order;

  const OrderDetailsPage({super.key, required this.order});

  static const _ink = Color(0xFF151512);
  static const _cream = Color(0xFFFFF5D3);
  static const _yellow = Color(0xFFFFE133);
  static const _muted = Color(0xFF77776B);
  static const _line = Color(0xFFEBEBE3);

  ({String label, String hint, Color tone}) _statusMeta(String status) {
    switch (status) {
      case 'pending':
      case 'awaiting_approval':
        return (
          label: 'بانتظار الموافقة',
          hint: 'المتجر بيراجع طلبك',
          tone: _yellow,
        );
      case 'processing':
      case 'preparing':
        return (
          label: 'جاري التجهيز',
          hint: 'المتجر بدأ يجهّز طلبك',
          tone: _yellow,
        );
      case 'ready':
        return (
          label: 'جاهز للاستلام',
          hint: 'تقدر تستلم طلبك دلوقتي',
          tone: _yellow,
        );
      case 'shipped':
      case 'out_for_delivery':
        return (
          label: 'في الطريق إليك',
          hint: 'الطلب في طريقه لعنوانك',
          tone: _yellow,
        );
      case 'delivered':
      case 'completed':
        return (
          label: 'تم التسليم',
          hint: 'نتمنى تكون التجربة عجبتك',
          tone: _yellow,
        );
      case 'cancelled':
        return (
          label: 'ملغي',
          hint: 'الطلب اتلغى',
          tone: const Color(0xFFFF8A80),
        );
      default:
        return (label: status, hint: 'بنحدّث حالة الطلب', tone: _yellow);
    }
  }

  String _money(double v) => '${(v).toStringAsFixed(2)} ج.م';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final meta = _statusMeta(order.status);
    final date = order.createdAt;
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} · ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    final hasPoints = order.pointsEarned > 0;
    final hasCashback = order.cashbackEarned > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F5),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _topBar(context, t),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _statusCard(meta, dateStr),
                  const SizedBox(height: 14),
                  _qrCard(),
                  const SizedBox(height: 14),
                  _storeRow(),
                  if (hasPoints || hasCashback) ...[
                    const SizedBox(height: 14),
                    _earnedRow(hasPoints, hasCashback),
                  ],
                  const SizedBox(height: 14),
                  _productsCard(t),
                  const SizedBox(height: 14),
                  _summaryCard(),
                  const SizedBox(height: 14),
                  _paymentCard(t),
                  const SizedBox(height: 22),
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _ink,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'العودة لطلباتي',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, AppLocalizations t) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.chevron_left, size: 22, color: _ink),
            ),
          ),
          Expanded(
            child: Text(
              'تفاصيل الطلب',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ),
          const Text(
            'كريدتس',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard(
    ({String label, String hint, Color tone}) meta,
    String dateStr,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'حالة الطلب',
                      style: TextStyle(fontSize: 10, color: Color(0xFFB9B9AE)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta.label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: meta.tone,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta.hint,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFB9B9AE),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Image.asset(
                'assets/pics/lock.png',
                width: 62,
                height: 62,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0x33FFFFFF)),
          ),
          _darkRow('رقم الطلب', '#${order.orderNumber}'),
          const SizedBox(height: 8),
          _darkRow('تاريخ الطلب', dateStr),
        ],
      ),
    );
  }

  Widget _darkRow(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFFB9B9AE)),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _qrCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Text(
            'كود طلبك',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: QrImageView(
              data: order.orderNumber,
              size: 150,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            order.orderNumber,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: _ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'اعرض الكود للمتجر ليقوم بمسحه',
            style: TextStyle(fontSize: 11, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _storeRow() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                (order.businessLogo != null && order.businessLogo!.isNotEmpty)
                ? Image.network(
                    order.businessLogo!.startsWith('http')
                        ? order.businessLogo!
                        : '${ApiConfig.serverUrl}${order.businessLogo}',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.storefront, size: 20),
                  )
                : const Icon(Icons.storefront, size: 20, color: _muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'المتجر',
                  style: TextStyle(fontSize: 10, color: _muted),
                ),
                Text(
                  order.businessName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_left, size: 18, color: _muted),
        ],
      ),
    );
  }

  Widget _earnedRow(bool hasPoints, bool hasCashback) {
    return Row(
      children: [
        if (hasPoints)
          Expanded(
            child: _earnedCard(
              image: 'assets/pics/coin.png',
              label: 'النقاط المكتسبة',
              value: '+${order.pointsEarned} نقطة',
            ),
          ),
        if (hasPoints && hasCashback) const SizedBox(width: 12),
        if (hasCashback)
          Expanded(
            child: _earnedCard(
              image: 'assets/pics/cashback.png',
              label: 'كاش باك مكتسب',
              value: '+${(order.cashbackEarned).toStringAsFixed(2)} ج.م',
            ),
          ),
      ],
    );
  }

  Widget _earnedCard({
    required String image,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: _muted),
                ),
              ),
              Image.asset(image, width: 22, height: 22, fit: BoxFit.contain),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _productsCard(AppLocalizations t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'المنتجات',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          const SizedBox(height: 10),
          if (order.items.isEmpty)
            Row(
              children: const [
                Text('-', style: TextStyle(fontSize: 14, color: _muted)),
                Spacer(),
                Text(
                  'تفاصيل المنتجات غير متاحة',
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            )
          else
            ...order.items.map(
              (it) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      margin: const EdgeInsetsDirectional.only(end: 10),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F8F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ((it.imageUrl ?? '').isEmpty)
                          ? const Icon(
                              Icons.fastfood_outlined,
                              size: 18,
                              color: _muted,
                            )
                          : Image.network(
                              it.imageUrl!.startsWith('http')
                                  ? it.imageUrl!
                                  : '${ApiConfig.serverUrl}${it.imageUrl}',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.fastfood_outlined,
                                size: 18,
                                color: _muted,
                              ),
                            ),
                    ),
                    Expanded(
                      child: Text(
                        '${it.name} × ${it.quantity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _ink),
                      ),
                    ),
                    Text(
                      '${(it.price * it.quantity).toStringAsFixed(2)} ج.م',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'ملخص الحساب',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _sumRow('المجموع الفرعي', _money(order.subtotal)),
          for (final line in orderDiscountLines(order)) ...[
            const SizedBox(height: 8),
            _sumRow(
              line.$1,
              '-${line.$2.toStringAsFixed(2)} ج.م',
              color: const Color(0xFFF75C0A),
            ),
          ],
          if (order.shippingFee > 0) ...[
            const SizedBox(height: 8),
            _sumRow('الشحن', _money(order.shippingFee)),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _line),
          ),
          Row(
            children: [
              const Text(
                'المدفوع',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const Spacer(),
              Text(
                _money(order.total),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                ),
              ),
            ],
          ),
          if (orderPaymentLabel(order.paymentMethod).isNotEmpty) ...[
            const SizedBox(height: 10),
            _sumRow('طريقة الدفع', orderPaymentLabel(order.paymentMethod)),
          ],
          if (order.networkCreditsUsed > 0) ...[
            const SizedBox(height: 10),
            _sumRow(
              'خصم كريدتس الشبكة (${order.networkCreditsUsed} كريديت)',
              '-${_money(order.networkDiscount)}',
              color: const Color(0xFF1E9E5A),
            ),
          ],
          if (order.pointsEarned > 0 || order.cashbackEarned > 0 || order.networkCreditsShown > 0) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: _line),
            ),
            if (order.pointsEarned > 0)
              _sumRow(
                'كسبت من الطلب',
                '+${order.pointsEarned} نقطة',
                color: const Color(0xFF1E9E5A),
              ),
            if (order.cashbackEarned > 0) ...[
              const SizedBox(height: 8),
              _sumRow(
                'كاش باك من الطلب',
                '+${_money(order.cashbackEarned)}',
                color: const Color(0xFF1E9E5A),
              ),
            ],
            if (order.networkCreditsShown > 0) ...[
              const SizedBox(height: 8),
              _sumRow(
                order.networkEarnPaid ? 'كريدتس الشبكة من الطلب' : 'هتكسب من الشبكة لما يكتمل',
                '+${order.networkCreditsShown} كريديت',
                color: const Color(0xFF1E9E5A),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _sumRow(String label, String value, {Color color = _ink}) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _paymentCard(AppLocalizations t) {
    final isBranch = order.shippingMethod == 'branch';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'طريقة الدفع',
                style: TextStyle(fontSize: 10, color: _muted),
              ),
              const Spacer(),
              Text(
                isBranch ? 'استلم من الفرع' : 'توصيل',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _line),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_BranchInfo(order: order, isBranch: isBranch)],
                ),
              ),
              Image.asset(
                'assets/pics/place.png',
                width: 46,
                height: 46,
                fit: BoxFit.contain,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The pick-up branch: the order carries only `branchId`, so the name and phone
/// come from the store's branch list (this is what the old sheet did too).
class _BranchInfo extends StatefulWidget {
  final CustomerOrderItem order;
  final bool isBranch;

  const _BranchInfo({required this.order, required this.isBranch});

  @override
  State<_BranchInfo> createState() => _BranchInfoState();
}

class _BranchInfoState extends State<_BranchInfo> {
  Map<String, dynamic>? _branch;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final order = widget.order;
    if (!widget.isBranch || order.businessId == null || order.branchId == null)
      return;
    try {
      final list = await BranchService.fetchForBusiness(order.businessId!);
      if (!mounted) return;
      setState(() {
        _branch = list.firstWhere(
          (b) => b['id']?.toString() == order.branchId,
          orElse: () => <String, dynamic>{},
        );
      });
    } catch (_) {
      // best-effort: the row falls back to the address on the order
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final name = widget.isBranch
        ? ((_branch?['name']?.toString() ?? '').isNotEmpty
              ? _branch!['name'].toString()
              : (_branch == null
                    ? '...'
                    : [
                        order.shippingAddress,
                        order.shippingCity,
                      ].where((s) => (s ?? '').isNotEmpty).join(' · ')))
        : 'توصيل للعنوان';
    final phone = (_branch?['phone']?.toString() ?? order.shippingPhone ?? '')
        .trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'فرع الاستلام',
          style: TextStyle(fontSize: 10, color: Color(0xFF77776B)),
        ),
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF151512),
          ),
        ),
        if (phone.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.phone_outlined,
                size: 14,
                color: Color(0xFF77776B),
              ),
              const SizedBox(width: 6),
              Text(
                phone,
                style: const TextStyle(fontSize: 12, color: Color(0xFF151512)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// What came off the order, line by line: points, cashback, a voucher or coupon, and anything else. The lines always
/// add up to the order's discount (or to the parts, when the order keeps no total discount).
List<(String, double)> orderDiscountLines(CustomerOrderItem order) {
  final lines = <(String, double)>[];
  if (order.pointsDiscount > 0) {
    lines.add((
      order.pointsRedeemed > 0
          ? 'خصم النقاط (${order.pointsRedeemed} نقطة)'
          : 'خصم النقاط',
      order.pointsDiscount,
    ));
  }
  if (order.cashbackUsed > 0) lines.add(('كاش باك', order.cashbackUsed));
  final parts = lines.fold<double>(0, (sum, l) => sum + l.$2);
  final rest = order.discount - parts;
  final code = (order.voucherCode ?? '').trim();
  if (rest > 0.004) {
    lines.add((code.isEmpty ? 'خصم' : 'قسيمة $code', rest));
  }
  return lines;
}

/// The store's own words for how it was paid; the short codes of app orders are translated.
String orderPaymentLabel(String? method) {
  final m = (method ?? '').trim();
  return switch (m.toLowerCase()) {
    'cash' || 'cod' => 'كاش',
    'card' || 'online' || 'paymob' => 'أونلاين',
    'wallet' => 'المحفظة',
    _ => m,
  };
}
