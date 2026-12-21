import 'package:flutter/material.dart';
import '../l10n/locale_provider.dart';

class DirectionWrapper extends StatelessWidget {
  final Widget child;

  const DirectionWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeNotifier,
      builder: (context, locale, _) {
        return Directionality(
          textDirection: locale.languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child,
        );
      },
    );
  }
}
