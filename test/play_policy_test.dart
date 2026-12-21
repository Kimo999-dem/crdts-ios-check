import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/screens/games/models/game.dart';
import 'package:crdts/screens/games/widgets/game_rules_sheet.dart';
import 'package:crdts/screens/legal/legal.dart';

void main() {
  testWidgets('the consent line names the terms and the privacy policy', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: LegalConsentLine())));
    expect(find.textContaining('Terms and the Privacy Policy', findRichText: true), findsOneWidget);
  });

  testWidgets('deletion is only sent after the person agrees', (tester) async {
    var sent = 0;
    await tester.pumpWidget(MaterialApp(home: DeleteAccountScreen(sender: () async {
      sent++;
      return true;
    })));
    await tester.tap(find.byKey(const Key('delete-send')));
    await tester.pump();
    expect(sent, 0);
    await tester.tap(find.byKey(const Key('delete-agree')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('delete-send')));
    await tester.pumpAndSettle();
    expect(sent, 1);
    expect(find.textContaining('within 30 days'), findsOneWidget);
  });

  testWidgets('a game publishes its rules and the chance of each prize', (tester) async {
    final game = GameItem(
      id: 'g', businessId: 'b', gameType: 'spin_wheel', title: 'Wheel', maxPlaysPerDay: 1,
      prizes: [
        GamePrize(id: '1', name: '10 points', prizeType: 'points', probability: 30),
        GamePrize(id: '2', name: 'Nothing', prizeType: 'nothing', probability: 90),
      ],
    );
    expect(prizeChances(game).values.toList(), [25, 75]);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (c) => TextButton(onPressed: () => showGameRules(c, game), child: const Text('open')),
    ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('25%'), findsOneWidget);
    expect(find.textContaining('Google is not a sponsor'), findsOneWidget);
  });
}
