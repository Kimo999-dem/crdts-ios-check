import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/cashback/cashback_screen.dart';
import 'package:crdts/screens/wallet/points/points_screen.dart';

void main() {
  // Unroutable API: the pages render their empty state without real data.
  setUpAll(
    () => dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api'),
  );

  testWidgets('points + cashback pages: no «use points in store» bottom bar', (
    tester,
  ) async {
    Future<void> pumpPage(Widget page) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: page,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    await pumpPage(const PointsScreen());
    expect(find.text('استخدم نقاطك في المتجر'), findsNothing);

    await pumpPage(const CashbackScreen());
    expect(find.text('استخدم نقاطك في المتجر'), findsNothing);
  });
}
