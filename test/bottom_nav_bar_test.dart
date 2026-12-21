import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/bottom_nav_bar.dart';

Future<void> pumpNav(
  WidgetTester tester, {
  double bottomInset = 0,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            padding: EdgeInsets.only(bottom: bottomInset),
          ),
          child: const BottomNavBar(activeIndex: 0, onTap: _noop),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _noop(int _) {}

void main() {
  testWidgets('nav bar sits above the system navigation bar', (tester) async {
    // The phone's own nav bar (gesture pill / three buttons) shows up as a
    // bottom MediaQuery padding. The tabs must stay clear of it.
    const inset = 48.0;
    await pumpNav(tester, bottomInset: inset);

    final safe = tester.widget<SafeArea>(
      find.descendant(
        of: find.byType(BottomNavBar),
        matching: find.byType(SafeArea),
      ),
    );
    expect(safe.top, isFalse, reason: 'top padding comes from the screen');
    expect(safe.bottom, isTrue, reason: 'must reserve the system nav bar');

    final tabs = tester.getRect(find.byType(ImageIcon).first);
    final screen = tester.getRect(find.byType(Scaffold));
    expect(
      tabs.bottom,
      lessThanOrEqualTo(screen.bottom - inset + 0.5),
      reason: 'tabs must not sit under the system navigation bar',
    );
  });
}
