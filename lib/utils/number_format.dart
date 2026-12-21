String formatCompactNumber(String raw, {bool isArabic = false}) {
  final n = double.tryParse(raw) ?? 0;
  if (n < 1000) {
    if (n == n.truncateToDouble()) return n.toStringAsFixed(0);
    return raw;
  }
  final k = n / 1000;
  final rounded = k == k.truncateToDouble()
      ? k.toStringAsFixed(0)
      : k.toStringAsFixed(1);
  if (isArabic) return '$rounded ألف';
  return '${rounded}k';
}
