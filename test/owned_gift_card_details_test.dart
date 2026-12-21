import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/gift_cards/widgets/owned_gift_card_details_sheet.dart';

/// The owned gift-card screen has to carry a scannable QR of the RAW card
/// code (that is what the POS scanner feeds into the redeem flow) while the
/// code itself stays visible for manual entry.
void main() {
  testWidgets('owned gift card details: a scannable QR next to the raw code', (tester) async {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final usable = <String, dynamic>{
      'id': 'card-ok',
      'template_id': 'tpl-1',
      'template_name': 'كارت هدية',
      'title': 'كارت هدية',
      'code': 'GC-OK-1234',
      'value': 250,
      'remaining_value': 250,
      'is_redeemed': 0,
      'status': 'active',
      'expires_at': '2030-01-01 00:00:00',
      'business_id': 'b1',
    };
    final used = <String, dynamic>{
      'id': 'card-used',
      'template_id': 'tpl-1',
      'template_name': 'كارت هدية',
      'title': 'كارت هدية',
      'code': 'GC-USED-1',
      'value': 100,
      'remaining_value': 100,
      'is_redeemed': 1,
      'status': 'active',
      'expires_at': '2030-01-01 00:00:00',
      'business_id': 'b1',
    };

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: OwnedGiftCardDetailsScreen(
          group: OwnedGiftCardGroup(
            representative: usable,
            cards: [usable, used],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ---- the code is still readable for manual entry ----
    expect(find.text('GC-OK-1234'), findsOneWidget);
    expect(find.text('GC-USED-1'), findsOneWidget);

    // ---- exactly one scannable QR: the usable card ----
    expect(find.byType(QrImageView), findsOneWidget);
    expect(
      find.byKey(const ValueKey('gift-card-qr-GC-OK-1234')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('gift-card-qr-GC-USED-1')),
      findsNothing,
    );

    // ---- and the customer is told what to do with it ----
    expect(find.textContaining('امسح كود QR'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
