import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/wallet/widgets/wallet_balance_card.dart';
import 'package:crdts/screens/wallet/widgets/wallet_tile_card.dart';

void main() {
  testWidgets('wallet: balance card, rewards strip and a tile', (tester) async {
    var used = 0;
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    WalletBalanceCard(rewards: 9, vouchers: 1, giftCards: 0, onUseBalance: () => used++),
                    SizedBox(height: 14),
                    WalletRewardsStrip(rewards: 3),
                    SizedBox(height: 14),
                    WalletTileCard(
                      asset: 'assets/pics/coin.png',
                      label: 'النقاط',
                      value: '٥٢٠',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ---- balance card ----
    // the top card: the pitch, the three counts and «استخدم رصيدك» inside it
    expect(find.text('حساب واحد، متاجر كتير'), findsOneWidget);
    expect(find.text('كل مكافآتك\nفي مكان واحد.'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('wallet-hero-counts')), matching: find.text('٩')), findsOneWidget);
    expect(find.text('كروت هدايا'), findsOneWidget);
    final cardRect = tester.getRect(find.byType(WalletBalanceCard));
    final buttonRect = tester.getRect(find.byKey(const Key('wallet-use-balance')));
    expect(cardRect.contains(buttonRect.center), isTrue, reason: 'the button lives in the top card');
    await tester.tap(find.byKey(const Key('wallet-use-balance')));
    expect(used, 1);

    // ---- rewards strip ----
    expect(find.text('٣ مكافآت مستنينك'), findsOneWidget);
    expect(find.text('شوف المكافآت المتاحة ليك'), findsOneWidget);
    expect(find.text('مكافآت متاحة لك'), findsNothing);
    final stripRect = tester.getRect(find.byType(WalletRewardsStrip));
    expect(stripRect.height, lessThan(cardRect.height));

    // ---- tile: copy on the right, art on the left, no chevron ----
    expect(find.text('النقاط'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);

    final tileLabel = tester.getRect(find.text('النقاط'));
    final tileArt = tester.getRect(
      find.descendant(
        of: find.byType(WalletTileCard),
        matching: find.byType(Image),
      ),
    );
    // In Arabic the copy leads on the right (bigger x), the art is on the left.
    expect(
      tileArt.left,
      lessThan(tileLabel.left),
      reason: 'art sits on the left in Arabic, copy on the right',
    );

    // A clear gap between the figure and its label.
    final tileValue = tester.getRect(find.text('٥٢٠').last);
    expect(
      tileLabel.top - tileValue.bottom,
      greaterThanOrEqualTo(4),
      reason: 'the figure and its label must not be cramped',
    );

    // ---- the balance card art mirrors the tile: left in Arabic ----
    final cardArt = tester.getRect(
      find.descendant(
        of: find.byType(WalletBalanceCard),
        matching: find.byType(Image),
      ),
    );
    final cardLabel = tester.getRect(find.text('حساب واحد، متاجر كتير'));
    expect(
      cardArt.left,
      lessThan(cardLabel.left),
      reason: 'art on the left, copy on the right in Arabic',
    );

    expect(tester.takeException(), isNull);
  });
}