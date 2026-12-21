import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/notifications/notifications_screen.dart';
import 'package:crdts/services/notification_store.dart';

void main() {
  testWidgets('notifications screen: the inbox, and opening it clears the badge', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = NotificationStore.instance;

    // Server-shaped rows, as GET /notifications emits them (business joined).
    store.debugSeed([
      {
        'id': 'n-1',
        'business_id': 'biz-1',
        'business_name': 'بيتزا كينج',
        'business_logo': null,
        'title': 'جاتلك قسيمة جديدة 🎁',
        'message': 'جاتلك قسيمة "تجربة الخصم - 20%" — الكود: VCH-YA29CQ',
        'notification_type': 'voucher',
        'is_read': 0,
        'created_at': '2026-10-15 12:58:07',
      },
      {
        'id': 'n-2',
        'business_id': 'biz-1',
        'business_name': 'بيتزا كينج',
        'business_logo': null,
        'title': 'وصلتك مكافأة جديدة 🎉',
        'message': 'خصم 10% على طلبك القادم',
        'notification_type': 'reward',
        'is_read': 1,
        'created_at': '2026-10-07 12:57:14',
      },
    ]);
    expect(store.unreadCount.value, 1);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const NotificationsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Every notification is listed with the store that sent it.
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('جاتلك قسيمة جديدة 🎁'), findsOneWidget);
    expect(find.textContaining('VCH-YA29CQ'), findsOneWidget);
    expect(find.text('وصلتك مكافأة جديدة 🎉'), findsOneWidget);
    expect(find.text('بيتزا كينج'), findsNWidgets(2));

    // Opening the page is what "seen" means: the badge stops counting.
    expect(store.unreadCount.value, 0);
    expect(store.items.every((n) => n['is_read'] == 1), isTrue);

    expect(tester.takeException(), isNull);
  });
}
