/// The voucher a store sent for a cart the customer left: the checkout of that store applies it by itself.
/// [vouchers] is the checkout's own list (already limited to the store). Null when there is none to apply.
String? recoveryVoucherId(List<Map<String, dynamic>> vouchers, {DateTime? now}) {
  final at = now ?? DateTime.now();
  for (final v in vouchers) {
    if (v['source'] != 'cart_recovery') continue;
    if (v['is_used'] == 1 || v['is_used'] == true || v['is_active'] == 0 || v['is_active'] == false) continue;
    final ends = DateTime.tryParse('${v['expires_at'] ?? ''}');
    if (ends != null && !ends.isAfter(at)) continue;
    final id = '${v['id'] ?? ''}';
    if (id.isNotEmpty) return id;
  }
  return null;
}
