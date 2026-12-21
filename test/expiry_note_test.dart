import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/screens/wallet/widgets/expiry_note.dart';

void main() {
  final rows = [
    {'business_id': 'a', 'kind': 'cashback', 'amount': 70, 'expires_at': '2026-12-08T12:00:00.000Z'},
    {'business_id': 'a', 'kind': 'points', 'amount': 300, 'expires_at': '2026-12-09T12:00:00.000Z'},
    {'business_id': 'b', 'kind': 'cashback', 'amount': 5.5, 'expires_at': '2026-12-10T12:00:00.000Z'},
    {'business_id': 'a', 'kind': 'free', 'label': 'Free coffee', 'amount': 1, 'expires_at': '2026-12-11T12:00:00.000Z'},
  ];

  test('a store sees only its own batches of that kind', () {
    expect(expiringOf(rows, 'cashback', 'a').single['amount'], 70);
    expect(expiringOf(rows, 'cashback').length, 2);
    expect(expiringOf(rows, 'voucher'), isEmpty);
  });

  testWidgets('the note says how much ends and when', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          ExpiryNote(rows: expiringOf(rows, 'cashback', 'a'), kind: 'cashback'),
          ExpiryNote(rows: expiringOf(rows, 'free'), kind: 'free'),
          const ExpiryNote(rows: [], kind: 'points'),
        ]),
      ),
    ));
    expect(find.textContaining('70 EGP expire 8/12/2026'), findsOneWidget);
    expect(find.textContaining('Free coffee · ends 11/12/2026'), findsOneWidget);
    expect(find.byType(Icon), findsNWidgets(2));
  });
}
