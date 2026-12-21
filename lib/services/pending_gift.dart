/// A free-gift product the customer put «في السلة» from the free-gifts page. The gift is a one-use voucher, so what the
/// cart holds is its id: the next checkout at that store selects it, and it is forgotten once taken.
class PendingGift {
  PendingGift._();

  static String? _voucherId;

  static void set(String voucherId) => _voucherId = voucherId;

  static String? get peek => _voucherId;

  /// The id waiting for a checkout, or null. Reading it clears it.
  static String? take() {
    final id = _voucherId;
    _voucherId = null;
    return id;
  }

  static void clear() => _voucherId = null;
}
