import 'package:flutter/widgets.dart';

/// Arabic-Indic digits (٠-٩), used so numbers match the locale the user picked.
const List<String> arabicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Converts Western digits in [input] to Arabic-Indic ones.
String toArabicDigits(String input) {
  final buf = StringBuffer();
  for (final c in input.split('')) {
    final i = int.tryParse(c);
    buf.write(i == null ? c : arabicDigits[i]);
  }
  return buf.toString();
}

/// Reads a typed amount, whichever keyboard it came from: «٣٠٫٥» and "30.5"
/// are the same number. `double.tryParse` alone returns null for Arabic digits.
double? parseAmount(String input) {
  final buf = StringBuffer();
  for (final c in input.trim().split('')) {
    final i = arabicDigits.indexOf(c);
    if (i >= 0) {
      buf.write(i);
    } else if (c == '٫' || c == ',') {
      buf.write('.');
    } else {
      buf.write(c);
    }
  }
  return double.tryParse(buf.toString());
}

/// Renders [value] with Arabic-Indic digits under Arabic, Western otherwise.
String localizeNumber(BuildContext context, int value) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  return isAr ? toArabicDigits(value.toString()) : value.toString();
}
