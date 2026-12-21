import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/screens/wallet/game_gifts/game_gifts_screen.dart';
import 'package:crdts/screens/wallet/game_gifts/widgets/game_gift_ticket.dart';
import 'package:crdts/services/pending_gift.dart';
import 'package:crdts/services/wallet_service.dart';

/// The free-gifts page holds FREE PRODUCTS only (from games, rewards or partnerships): vouchers, points and cashback never show
/// here. An unused product waits in «متاح» with its QR, code and «أضف إلى السلة»; a used one moves to the history.
Map<String, dynamic> gift(String id, String type, {num value = 50, String name = '', int won = 1, int used = 0, bool claimed = false, String? code, String kind = 'auto'}) => {
  'id': id,
  'prize_type': type,
  'prize_value': value,
  'prize_name_ar': name,
  'business_id': 'b1',
  'business_name': 'بيتزا كينج',
  'won': won,
  'created_at': '2026-11-24T10:00:00Z',
  'voucher_used': used,
  'claimed_voucher_id': claimed ? 'v-$id' : null,
  'claim_code': code,
  'kind': kind,
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PendingGift.clear();
  });

  Future<void> pump(WidgetTester tester, List<Map<String, dynamic>> rows, {Future<ClaimOutcome> Function(String)? claimer, Future<void> Function(GameGift)? openStore, List<Map<String, dynamic>> Function()? reload}) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: GameGiftsScreen(loader: () async => reload != null ? reload() : rows, claimer: claimer, openStore: openStore),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('only free products show; vouchers, points, cashback and lost plays never do', (tester) async {
    await pump(tester, [
      gift('lost1', 'try_again', won: 0),
      gift('lost2', 'nothing'),
      gift('pts', 'points', value: 50),
      gift('cash', 'cashback', value: 20),
      gift('vch', 'voucher', value: 30, claimed: true, code: '12345678'),
      gift('prod', 'free_product', value: 1, name: 'قهوة مجانية', kind: 'product'),
    ]);
    expect(find.byKey(const Key('gift-ticket-lost1')), findsNothing);
    expect(find.byKey(const Key('gift-ticket-lost2')), findsNothing);
    expect(find.byKey(const Key('gift-ticket-prod')), findsOneWidget);
    expect(find.byKey(const Key('gift-enjoy-prod')), findsOneWidget);
    for (final id in ['pts', 'cash', 'vch']) {
      expect(find.byKey(Key('gift-ticket-$id')), findsNothing);
    }
    await tester.tap(find.byKey(const Key('gifts-tab-history')));
    await tester.pumpAndSettle();
    for (final id in ['pts', 'cash', 'vch', 'prod']) {
      expect(find.byKey(Key('gift-ticket-$id')), findsNothing);
    }
  });

  testWidgets('a free product with an end date shows it on its card', (tester) async {
    await pump(tester, [
      {...gift('p1', 'free_product', value: 1, name: 'قهوة مجانية', kind: 'product'), 'expires_at': '2026-12-31T10:00:00Z'},
      gift('p2', 'free_product', value: 1, name: 'شاي مجاني', kind: 'product'),
    ]);
    expect(find.byKey(const Key('gift-expiry-p1')), findsOneWidget);
    expect(find.textContaining('تنتهي في'), findsOneWidget);
    expect(find.byKey(const Key('gift-expiry-p2')), findsNothing);
  });

  testWidgets('a used product moves to the history', (tester) async {
    await pump(tester, [gift('prod', 'free_product', name: 'قهوة', kind: 'product', claimed: true, code: '99999999', used: 1)]);
    expect(find.byKey(const Key('gift-ticket-prod')), findsNothing);
    await tester.tap(find.byKey(const Key('gifts-tab-history')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gift-ticket-prod')), findsOneWidget);
    expect(find.text('تم الاستخدام'), findsOneWidget);
  });

  testWidgets('enjoying a product collects it, then opens a sheet with the QR, the code and add to cart', (tester) async {
    var collected = false;
    final claimed = <String>[];
    GameGift? opened;
    await pump(
      tester,
      const [],
      reload: () => [gift('prod', 'free_product', name: 'قهوة مجانية', kind: 'product', claimed: collected, code: collected ? '55667788' : null)],
      claimer: (id) async {
        claimed.add(id);
        collected = true;
        return ClaimOutcome.ok;
      },
      openStore: (g) async => opened = g,
    );
    await tester.tap(find.byKey(const Key('gift-enjoy-prod')));
    await tester.pumpAndSettle();
    expect(claimed, ['prod']);
    expect(find.byKey(const Key('gift-qr')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('gift-code'))).data, '55667788');

    await tester.tap(find.byKey(const Key('gift-add-to-cart')));
    await tester.pumpAndSettle();
    expect(opened?.businessId, 'b1');
    // the gift's voucher waits for the store's checkout
    expect(PendingGift.peek, 'v-prod');
  });

  testWidgets('an already collected product opens its sheet without collecting again', (tester) async {
    final claimed = <String>[];
    await pump(
      tester,
      [gift('prod', 'free_product', name: 'قهوة', kind: 'product', claimed: true, code: '11112222')],
      claimer: (id) async {
        claimed.add(id);
        return ClaimOutcome.ok;
      },
    );
    await tester.tap(find.byKey(const Key('gift-enjoy-prod')));
    await tester.pumpAndSettle();
    expect(claimed, isEmpty);
    expect(find.byKey(const Key('gift-qr')), findsOneWidget);
  });

  testWidgets('a failed collect says so and opens nothing', (tester) async {
    await pump(
      tester,
      [gift('prod', 'free_product', name: 'قهوة', kind: 'product')],
      claimer: (_) async => ClaimOutcome.failed,
    );
    await tester.tap(find.byKey(const Key('gift-enjoy-prod')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gift-qr')), findsNothing);
  });

  test('a gift row is read the way the server describes it', () {
    expect(GameGift(gift('a', 'try_again', won: 0)).lost, isTrue);
    expect(GameGift(gift('a', 'points')).lost, isFalse);
    expect(GameGift(gift('a', 'points')).isProduct, isFalse);
    expect(GameGift(gift('a', 'free_product', kind: 'product')).available, isTrue);
    expect(GameGift(gift('a', 'free_product', kind: 'product', used: 1)).available, isFalse);
    expect(PendingGift.take(), isNull);
    PendingGift.set('x');
    expect(PendingGift.take(), 'x');
    expect(PendingGift.take(), isNull);
  });
}
