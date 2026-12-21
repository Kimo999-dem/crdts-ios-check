import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the customer hearted, kept on the device. The «اكتشف» cards and the
/// store page share this one notifier so a heart flips everywhere at once.
class FavoriteStores {
  FavoriteStores._();

  static const _key = 'favorite_store_ids';
  static final ValueNotifier<Set<String>> ids = ValueNotifier(<String>{});
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      ids.value = (prefs.getStringList(_key) ?? const []).toSet();
    } catch (_) {}
  }

  static bool isFavorite(String id) => ids.value.contains(id);

  static Future<void> toggle(String id) async {
    final next = Set<String>.of(ids.value);
    if (!next.remove(id)) next.add(id);
    ids.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, next.toList());
    } catch (_) {}
  }
}
