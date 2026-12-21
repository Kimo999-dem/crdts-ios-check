import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/home/widgets/redeem_code_card.dart';
import 'package:crdts/services/redeem_code_service.dart';

/// The code a store's checkout asked for shows on the home with the store and the minutes left, and goes away when it ends.
RedeemCodeInfo info({int seconds = 300}) => RedeemCodeInfo(
  code: '482913',
  businessId: 'b1',
  businessName: 'el3abd',
  expiresAt: DateTime.now().add(Duration(seconds: seconds)),
);

void main() {
  testWidgets('shows the code, the store and the time left', (tester) async {
    await tester.pumpWidget(MaterialApp(locale: const Locale('ar'), home: Scaffold(body: RedeemCodeCard(loader: () async => info()))));
    await tester.pump();
    expect(find.byKey(const Key('redeem-code-card')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('redeem-code-value'))).data, '482913');
    expect(find.textContaining('el3abd'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('redeem-code-left'))).data, matches(RegExp(r'^[45]:\d\d$')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('nothing shows without a code, or when it is over', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: RedeemCodeCard(loader: () async => null))));
    await tester.pump();
    expect(find.byKey(const Key('redeem-code-card')), findsNothing);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: RedeemCodeCard(loader: () async => info(seconds: 0)))));
    await tester.pump();
    expect(find.byKey(const Key('redeem-code-card')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the card disappears by itself when its time runs out', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: RedeemCodeCard(loader: () async => info(seconds: 2)))));
    await tester.pump();
    expect(find.byKey(const Key('redeem-code-card')), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('redeem-code-card')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a push about a code reloads it at once', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: RedeemCodeCard(loader: () async { calls++; return calls > 1 ? info() : null; }))));
    await tester.pump();
    expect(find.byKey(const Key('redeem-code-card')), findsNothing);
    RedeemCodeService.refresh();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('redeem-code-card')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
