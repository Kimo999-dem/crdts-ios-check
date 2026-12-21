import 'package:crdts/services/referral_link_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('a referral code reaches the app', () {
    test('from an opened link', () {
      expect(ReferralLinkService.codeFromUri(Uri.parse('https://crdts.app/ref/AB23CD45')), 'AB23CD45');
      expect(ReferralLinkService.codeFromUri(Uri.parse('https://www.crdts.app/ref/AB23CD45?x=1')), 'AB23CD45');
      expect(ReferralLinkService.codeFromUri(Uri.parse('https://crdts.app/ref/')), isNull);
      expect(ReferralLinkService.codeFromUri(Uri.parse('https://crdts.app/s/shop')), isNull);
    });

    test('from Google Play after the install', () {
      expect(ReferralLinkService.codeFromInstallReferrer('ref=AB23CD45&utm_source=crdts_referral'), 'AB23CD45');
      // some Play versions hand it back still encoded
      expect(ReferralLinkService.codeFromInstallReferrer('ref%3DAB23CD45%26utm_source%3Dcrdts_referral'), 'AB23CD45');
      // a normal install from the store: nothing
      expect(ReferralLinkService.codeFromInstallReferrer('utm_source=google-play&utm_medium=organic'), isNull);
      expect(ReferralLinkService.codeFromInstallReferrer(null), isNull);
    });
  });
}
