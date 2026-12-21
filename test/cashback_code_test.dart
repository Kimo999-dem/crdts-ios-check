import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/services/wallet_service.dart';
import 'package:crdts/shared/arabic_digits.dart';

import 'support/mock_wallet_http.dart';

void main() {
  test('amounts read the same from either keyboard', () {
    expect(parseAmount('٣٠'), 30);
    expect(parseAmount('٢٥٫٥'), 25.5);
    expect(parseAmount(' 30.5 '), 30.5);
    expect(parseAmount('12,5'), 12.5);
    expect(parseAmount('abc'), isNull);
  });

  test('the wallet code call returns the code or the refusal', () async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    final mock = MockWalletHttp();
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    const path = '/api/my-wallet/cashback/redeem-code';
    mock.postBodies[path] = (status: 201, body: {'code': '12345678'});
    expect((await WalletService.createCashbackRedemption('b1', 20))?['code'], '12345678');
    expect(mock.lastPostBody(path)?['amount'], 20);

    mock.postBodies[path] = (status: 400, body: {'error': 'cashback_no_active_campaign'});
    final refused = await WalletService.createCashbackRedemption('b1', 20);
    expect(refused?['code'], isNull);
    expect(refused?['error'], 'cashback_no_active_campaign');
  });
}
