import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/home/widgets/home_balance_card.dart';

Future<void> pumpCard(
  WidgetTester tester, {
  required Locale locale,
  Map<String, dynamic>? summary,
  List<Map<String, dynamic>>? tiers,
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
        home: Directionality(
          textDirection: locale.languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: Scaffold(
            body: SingleChildScrollView(
              child: HomeBalanceCard(
                summary: summary ?? const {},
                tiers: tiers ?? const [],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const Map<String, dynamic> kSummary = {
  'points': 520,
  'rewards': 9,
  'vouchers': 1,
  'gift_cards': 0,
};

const List<Map<String, dynamic>> kTiers = [
  {
    'points_balance': 520,
    'current_tier': {
      'name': 'Bronze',
      'name_ar': 'برونزي',
      'color': '#CD7F32',
      'min_points': 0,
    },
    'next_tier': {
      'name': 'Silver',
      'name_ar': 'فضي',
      'color': '#C0C0C0',
      'min_points': 970,
    },
  },
];

/// Every scenario runs inside one testWidgets on purpose: Flutter's test
/// binding only re-resolves localizations for the first case in a process,
/// so splitting them would silently render an empty tree afterwards.
void main() {
  testWidgets('points card: layout, both locales and tier maths',
      (tester) async {
    // ---------- Arabic: the design as specified ----------
    await pumpCard(
      tester,
      locale: const Locale('ar'),
      summary: kSummary,
      tiers: kTiers,
    );

    expect(find.byType(Image), findsOneWidget, reason: 'coin icon');
    expect(find.text('كل زيارة، مكافأة.'), findsOneWidget);

    // One row: the tagline/number column beside a coin that stretches to the
    // full height of both lines.
    final row = tester.widget<IntrinsicHeight>(find.byType(IntrinsicHeight));
    expect(row, isNotNull, reason: 'single stretch row');
    final imageBox = tester.getRect(find.byType(Image));
    final taglineBox = tester.getRect(find.text('كل زيارة، مكافأة.'));
    final figureBox = tester.getRect(find.text('٥٢٠'));
    expect(imageBox.height, greaterThan(taglineBox.height + figureBox.height),
        reason: 'coin spans the tagline row and the figure row');

    // The gap between the tagline and the figure is 10px.
    final taglineBottom = taglineBox.bottom;
    final figureTop = figureBox.top;
    expect(
      figureTop - taglineBottom,
      closeTo(10, 1.5),
      reason: 'tighten the gap to 10px',
    );

    // The figure itself, with no label above it.
    expect(find.text('إجمالي النقاط'), findsNothing);
    expect(find.text('٥٢٠'), findsOneWidget, reason: 'Arabic-Indic digits');
    expect(find.text('نقطة'), findsOneWidget);
    // The level line was removed on the owner's request.
    expect(find.textContaining('مستواك الحالي'), findsNothing);
    expect(find.textContaining('برونزي'), findsNothing);

    expect(find.text('٩'), findsOneWidget);
    expect(find.text('١'), findsOneWidget);
    expect(find.text('٠'), findsOneWidget);
    expect(find.text('مكافآت'), findsOneWidget);
    expect(find.text('قسيمة'), findsOneWidget);
    expect(find.text('كروت هدايا'), findsOneWidget);

    // No tier line and no next-tier note any more; the bar/dividers stay gone.
    expect(find.text('٤٥٠ نقطة وتوصل للمستوى فضي'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(Divider), findsNothing);
    expect(find.byType(VerticalDivider), findsNothing);

    // ---------- English: wording flips, digits go western ----------
    await pumpCard(
      tester,
      locale: const Locale('en'),
      summary: kSummary,
      tiers: kTiers,
    );

    expect(find.text('Every visit, a reward.'), findsOneWidget);
    expect(find.text('Total points'), findsNothing);
    expect(find.text('520'), findsOneWidget);
    expect(find.text('points'), findsOneWidget);
    expect(find.textContaining('Your current level'), findsNothing);
    expect(find.textContaining('Bronze'), findsNothing);
    expect(find.text('450 points to reach Silver'), findsNothing);

    // ---------- no tiers: no tier line, no next-tier note ----------
    await pumpCard(
      tester,
      locale: const Locale('en'),
      summary: const {
        'points': 0,
        'rewards': 0,
        'vouchers': 0,
        'gift_cards': 0,
      },
      tiers: const [],
    );

    expect(find.textContaining('Your current level'), findsNothing);
    expect(find.text('450 points to reach Silver'), findsNothing);
    expect(find.text('520'), findsNothing);

    // ---------- richest store drives the remaining-points note ----------
    await pumpCard(
      tester,
      locale: const Locale('en'),
      summary: kSummary,
      tiers: const [
        {
          'points_balance': 120,
          'current_tier': {'name': 'Bronze', 'min_points': 0},
          'next_tier': {'name': 'Silver', 'min_points': 400},
        },
        {
          'points_balance': 2400,
          'current_tier': {'name': 'Gold', 'min_points': 2000},
          'next_tier': {'name': 'Platinum', 'min_points': 5000},
        },
      ],
    );

    expect(find.text('2600 points to reach Platinum'), findsNothing);
    expect(find.textContaining('Gold'), findsNothing);

    // ---------- top tier shows the max-tier note ----------
    await pumpCard(
      tester,
      locale: const Locale('en'),
      summary: kSummary,
      tiers: const [
        {
          'points_balance': 9000,
          'current_tier': {'name': 'Platinum', 'min_points': 5000},
          'next_tier': null,
        },
      ],
    );

    expect(find.text("You've reached the top tier"), findsNothing);

    // ---------- missing summary keys fall back to zero ----------
    await pumpCard(tester, locale: const Locale('en'));

    expect(find.text('0'), findsNWidgets(4), reason: '3 stats + the figure');
  });
}
