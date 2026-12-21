import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/app_header.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/notification_store.dart';

/// Pumps [AppHeader] inside a real MaterialApp + CartProvider so localizations,
/// theme and Directionality resolve exactly like the running app.
///
/// Every scenario lives in a single test on purpose: Flutter's test binding
/// only re-resolves localizations for the first test case in a process, so
/// splitting these into separate `testWidgets` blocks silently renders an
/// empty tree from the second one onward. The helper takes the callbacks as
/// arguments so tap assertions can still be isolated per scenario.
Future<void> pumpHeader(
  WidgetTester tester, {
  required Locale locale,
  String userName = 'كريم',
  VoidCallback? onNotificationTap,
  VoidCallback? onCartTap,
  VoidCallback? onProfileTap,
}) async {
  await tester.pumpWidget(
    CartProvider(
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Directionality(
            textDirection: locale.languageCode == 'ar'
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: AppHeader(
              userName: userName,
              onProfileTap: onProfileTap ?? () {},
              onNotificationTap: onNotificationTap ?? () {},
              onCartTap: onCartTap ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home app bar: content, layout, palette and taps', (tester) async {
    // ================= Arabic (RTL) =================
    await pumpHeader(tester, locale: const Locale('ar'));

    expect(find.text('أهلاً، كريم'), findsOneWidget,
        reason: 'localised greeting must carry the name');
    expect(find.text('كريدتس'), findsNothing,
        reason: 'the wordmark was dropped from the app bar');
    expect(find.byType(Image), findsOneWidget, reason: 'brand mark');
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);

    // The mark leads the greeting: in RTL that is the right-hand edge.
    expect(
      tester.getTopLeft(find.byType(Image)).dx,
      greaterThan(tester.getTopLeft(find.text('أهلاً، كريم')).dx),
      reason: 'RTL: logo at the leading (right) edge, greeting after it',
    );

    // The icons stay on the trailing side.
    final bellAr = tester.getTopLeft(find.byIcon(Icons.notifications_outlined)).dx;
    expect(
      bellAr,
      lessThan(tester.getTopLeft(find.text('أهلاً، كريم')).dx),
      reason: 'RTL: bell to the left of the greeting',
    );

    // ---- English (LTR) ----
    await pumpHeader(tester, locale: const Locale('en'), userName: 'Karim');

    expect(find.text('Hello, Karim'), findsOneWidget);
    expect(find.text('CRDTS'), findsNothing, reason: 'no wordmark in English either');
    expect(
      tester.getTopLeft(find.byType(Image)).dx,
      lessThan(tester.getTopLeft(find.text('Hello, Karim')).dx),
      reason: 'LTR: logo first, then the greeting',
    );
    final bellEn = tester.getTopLeft(find.byIcon(Icons.notifications_outlined)).dx;
    expect(
      bellEn,
      greaterThan(tester.getTopLeft(find.text('Hello, Karim')).dx),
      reason: 'LTR: bell on the trailing side',
    );

    // ================= back to Arabic =================
    await pumpHeader(tester, locale: const Locale('ar'));
    expect(find.text('أهلاً، كريم'), findsOneWidget,
        reason: 'switching back must still resolve translations');

    // ================= blank name falls back =================
    await pumpHeader(
      tester,
      locale: const Locale('en'),
      userName: '   ',
    );
    expect(find.text('Hello'), findsOneWidget,
        reason: 'a blank name must not render "Hello, "');

    // ================= only the first name is used =================
    await pumpHeader(
      tester,
      locale: const Locale('en'),
      userName: 'Karim Samir',
    );
    expect(find.text('Hello, Karim'), findsOneWidget,
        reason: 'the greeting must stop at the first space');
    expect(find.text('Hello, Karim Samir'), findsNothing);

    await pumpHeader(
      tester,
      locale: const Locale('ar'),
      userName: 'كريم سمير',
    );
    expect(find.text('أهلاً، كريم'), findsOneWidget,
        reason: 'Arabic names are trimmed the same way');

    // A single-word name is left alone.
    await pumpHeader(
      tester,
      locale: const Locale('ar'),
      userName: 'Ahmedsawah',
    );
    expect(find.text('أهلاً، Ahmedsawah'), findsOneWidget);

    // ================= taps are wired =================
    var notificationTaps = 0;
    var cartTaps = 0;
    var profileTaps = 0;

    await pumpHeader(
      tester,
      locale: const Locale('ar'),
      userName: 'كريم',
      onNotificationTap: () => notificationTaps++,
      onCartTap: () => cartTaps++,
      onProfileTap: () => profileTaps++,
    );

    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await tester.tap(find.text('أهلاً، كريم'));
    await tester.pumpAndSettle();

    expect(notificationTaps, 1);
    expect(cartTaps, 1);
    expect(profileTaps, 1);

    // ================= unread notifications badge =================
    NotificationStore.instance.unreadCount.value = 3;
    await pumpHeader(tester, locale: const Locale('ar'), userName: 'كريم');
    expect(find.text('3'), findsOneWidget,
        reason: 'the bell carries the unread notification count');

    NotificationStore.instance.unreadCount.value = 0;
    await pumpHeader(tester, locale: const Locale('ar'), userName: 'كريم');
    expect(find.text('3'), findsNothing,
        reason: 'a fully-read inbox shows no badge');
  });
}
