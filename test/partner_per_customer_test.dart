import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// A partner campaign's «الحد لكل عميل» is read from the server and shown; reached, the app stops promising a reward.
PartnerCampaignCard card({int per = 1, int earned = 0}) => PartnerCampaignCard.fromJson({
  'id': 'c1',
  'number': 1,
  'terms': {'min': 300, 'type': 'percent', 'value': 20, 'cap': 60, 'valid': 7, 'channel': 'الفروع والأونلاين', 'per': per},
  'from': {'id': 's1', 'name': 'حلواني العبد'},
  'to': {'id': 's2', 'name': 'Smoothie Paradise'},
  'earned_by_me': earned,
});

void main() {
  test('the per-customer limit is read and worded', () {
    expect(card().terms.per, 1);
    expect(card().terms.perCustomer(true), 'مرة واحدة لكل عميل');
    expect(card(per: 2).terms.perCustomer(true), 'مرتين لكل عميل');
    expect(card(per: 3).terms.perCustomer(true), '٣ مرات لكل عميل');
    expect(card(per: 0).terms.perCustomer(true), isNull);
  });

  test('the campaign no longer says «with every order» when it is limited', () {
    expect(partnerCampaignSubline(card(), true), 'بطلب مؤهل من حلواني العبد · مرة واحدة لكل عميل');
    expect(partnerCampaignSubline(card(per: 0), true), 'مع كل طلب مؤهل من حلواني العبد');
  });

  test('reached: the customer is told they already got it', () {
    expect(card(earned: 1).limitReached, isTrue);
    expect(card(earned: 0).limitReached, isFalse);
    expect(partnerCampaignSubline(card(earned: 1), true), contains('خدت مكافأة الحملة دي قبل كده'));
  });

  test('the limit shows in «قبل ما تطلب» and in the terms', () {
    expect(partnerBeforeYouOrder(card(), true).any((r) => r.$1 == 'الحد لكل عميل' && r.$2 == 'مرة واحدة لكل عميل'), isTrue);
    expect(partnerTermsList(card(), true).any((t) => t.contains('مرة واحدة لكل عميل')), isTrue);
  });

  test('a store deal knows when its limit is reached', () {
    final d = PartnerDeal.fromJson({
      'campaign_id': 'c1',
      'partner': {'id': 'p1', 'name': 'Smoothie'},
      'terms': {'min': 300, 'type': 'percent', 'value': 20, 'per': 1},
      'earned_by_me': 1,
    });
    expect(d.limitReached, isTrue);
  });
}
