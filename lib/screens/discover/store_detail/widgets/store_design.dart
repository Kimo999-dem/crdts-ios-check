import 'package:flutter/material.dart';

import '../../../../config/api_config.dart';

/// Tokens of the store page from the Figma frame «شراكات» (Frame 6): the page
/// sits on a warm off-white, cards are white with a hairline, ink is #201F1A.
class StoreDesign {
  StoreDesign._();

  static const Color page = Color(0xFFFAF9F6);
  static const Color strip = Color(0xFFF7F5ED);
  static const Color ink = Color(0xFF201F1A);
  static const Color muted = Color(0xFF6C695F);
  static const Color sub = Color(0xFF535045);
  static const Color sub2 = Color(0xFF4E4C44);
  static const Color line = Color(0xFFE6E3D9);
  static const Color hairline = Color(0xFFEFEDE6);
  static const Color yellow = Color(0xFFFFE235);
  static const Color orange = Color(0xFFF55C0A);
  static const Color cream = Color(0xFFFFF3D0);
  static const Color brown = Color(0xFF8A4A12);
  static const Color link = Color(0xFF89431C);
  static const Color hero = Color(0xFF25241F);

  /// White card with the soft hairline border all the page's cards share.
  static BoxDecoration card({double radius = 16}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: hairline, width: 1.5),
  );

  /// Resolves an image path from the API into a loadable URL.
  static String url(String path) =>
      path.startsWith('http') ? path : '${ApiConfig.serverUrl}$path';

  /// A network picture that falls back to a quiet placeholder.
  static Widget picture(
    String? path, {
    IconData fallback = Icons.image_outlined,
    BoxFit fit = BoxFit.cover,
  }) {
    Widget placeholder() => Container(
      color: const Color(0xFFF3F1EA),
      alignment: Alignment.center,
      child: Icon(fallback, size: 34, color: const Color(0xFFB9B6AB)),
    );
    if (path == null || path.trim().isEmpty) return placeholder();
    return Image.network(
      url(path.trim()),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => placeholder(),
    );
  }
}
