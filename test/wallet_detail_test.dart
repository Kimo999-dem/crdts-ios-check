import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/wallet/widgets/wallet_detail_parts.dart';
import 'package:crdts/screens/wallet/widgets/wallet_scaffold.dart';

void main() {
  testWidgets('wallet detail parts follow the new design', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var footerTaps = 0;

    await tester.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: WalletScaffold(
              title: 'نقاطي',
              loading: false,
              isEmpty: false,
              emptyText: 'فاضي',
              emptyIcon: Icons.star,
              header: Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: WalletPageBalanceCard(
                  label: 'إجمالي نقاطك',
                  value: '٥٠',
                  unit: 'نقطة',
                  asset: 'assets/pics/coin.png',
                ),
              ),
              footer: WalletUseBalanceButton(label: 'استخدم نقاطك في المتجر'),
              child: Text('list'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ---- title beside the arrow, not centred ----
    expect(find.text('نقاطي'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget,
        reason: 'back points forward in Arabic');
    final arrowBox = tester.getRect(find.byIcon(Icons.arrow_forward));
    final titleBox = tester.getRect(find.text('نقاطي'));
    expect(arrowBox.left, greaterThan(titleBox.left),
        reason: 'arrow on the right, title to its left in Arabic');

    // ---- black balance card ----
    expect(find.text('إجمالي نقاطك'), findsOneWidget);
    expect(find.text('٥٠'), findsOneWidget);
    expect(find.text('نقطة'), findsOneWidget);
    final card = tester.widget<Container>(
      find.descendant(
        of: find.byType(WalletPageBalanceCard),
        matching: find.byType(Container),
      ).first,
    );
    expect((card.decoration as BoxDecoration).color, Colors.black);

    // ---- black footer button ----
    expect(find.text('استخدم نقاطك في المتجر'), findsOneWidget);
    final footer = tester.widget<Material>(
      find.descendant(
        of: find.byType(WalletUseBalanceButton),
        matching: find.byType(Material),
      ),
    );
    expect(footer.color, Colors.black);
    expect(footerTaps, 0);

    expect(tester.takeException(), isNull);
  });
}