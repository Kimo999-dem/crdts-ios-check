import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/discover/store_detail/store_detail_screen.dart';
import 'package:crdts/services/socket_service.dart';
import 'package:crdts/services/store_service.dart';

import 'mock_wallet_http.dart';

/// Pumps the store page the way the app shows it (Arabic, 390 wide) over canned
/// HTTP answers, so a test can tap the tabs and, when `STORE_SHOT_DIR` is set,
/// write a PNG of the page to compare with the Figma frames.
class StorePageHarness {
  StorePageHarness(this.tester);
  final WidgetTester tester;
  final GlobalKey _shot = GlobalKey();
  late final MockWalletHttp mock;
  HttpOverrides? _previous;

  Future<void> open({bool withDeal = false, bool withPlans = false, double height = 1300}) async {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    mock = MockWalletHttp()
      ..getBodies['/api/public/product-categories/s1'] = {
        'data': [
          {'id': 'c1', 'name': 'Pizza', 'name_ar': 'بيتزا', 'slug': 'pizza'},
          {'id': 'c2', 'name': 'Extras', 'name_ar': 'إضافات', 'slug': 'extras'},
          {'id': 'c3', 'name': 'Drinks', 'name_ar': 'مشروبات', 'slug': 'drinks'},
        ],
      }
      ..getBodies['/api/public/products/s1'] = {
        'data': [
          {
            'id': 'p1',
            'name': 'رانش تشيكن',
            'price': 180,
            'category': 'pizza',
            'description': 'منتج إيطالي مكون من بيتزا هوت بوج',
            'allow_points_purchase': true,
            'max_points_discount_percent': 20,
            'points_price': 100,
            'allow_referral': true,
          },
          {'id': 'p2', 'name': 'كيس شاي أخضر', 'price': 85, 'category': 'drinks'},
          {'id': 'p3', 'name': 'قهوة مختصة ٢٥٠ جم', 'price': 250, 'category': 'drinks'},
          {'id': 'p4', 'name': 'أصابع مقرمشة', 'price': 90, 'category': 'extras'},
        ],
      }
      ..getBodies['/api/public/rewards/s1'] = {
        'data': [
          {
            'id': 'r1',
            'name': 'منتج مجاني',
            'reward_type': 'freebie',
            'points_required': 0,
          },
          {
            'id': 'r2',
            'name': 'خصم ١٥٪',
            'reward_type': 'discount',
            'discount_type': 'percentage',
            'discount_value': 15,
            'points_required': 0,
          },
          {
            'id': 'r3',
            'name': 'خصم ٥٠ ج.م',
            'reward_type': 'discount',
            'discount_type': 'fixed',
            'discount_value': 50,
            'points_required': 0,
          },
        ],
      }
      ..getBodies['/api/public/offers/s1'] = {
        'data': [
          {
            'id': 'o1',
            'business_id': 's1',
            'title': 'خصومات نار',
            'discount_type': 'percentage',
            'discount_value': 20,
            'min_purchase': 150,
            'end_date': '2026-11-30T10:00:00.000Z',
            'product_ids': ['p1'],
          },
        ],
      }
      ..getBodies['/api/public/gift-card-templates/s1'] = {
        'data': [
          {
            'id': 'g1',
            'business_id': 's1',
            'name': 'غدا على حسابي',
            'preset_amounts': [300, 600],
          },
        ],
      }
      ..getBodies['/api/my-store-stats/s1'] = {'points': 7435, 'visits': 39}
      ..getBodies['/api/public/store-banners/s1'] = {
        'data': [
          {'id': 'b1', 'image_url': '/uploads/b1.png', 'link_type': 'none'},
          {'id': 'b2', 'image_url': '/uploads/b2.png', 'link_type': 'none'},
        ],
      };
    if (withPlans) {
      mock.getBodies['/api/public/membership-plans/s1'] = {
        'data': [
          {'id': 'pl1', 'business_id': 's1', 'name': 'Gold', 'price': 100, 'billing_cycle': 'monthly'},
        ],
      };
    }
    if (withDeal) {
      mock.getBodies['/api/partner-deals/public/s1'] = {
        'data': [
          {
            'campaign_id': 'c1',
            'partner': {'id': 'p9', 'name': 'بيلي', 'logo_url': null},
            'terms': {
              'min': 300,
              'type': 'percent',
              'value': 20,
              'cap': 60,
              'valid': 7,
              'channel': 'الفروع',
            },
          },
        ],
      };
    }
    _previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = _previous);

    await tester.runAsync(() async {
      final loader = FontLoader('Vazirmatn');
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        final bytes = await File(
          'assets/fonts/Vazirmatn/static/Vazirmatn-$w.ttf',
        ).readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    });

    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: CartProvider(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Vazirmatn'),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: StoreDetailScreen(
              store: StoreItem(
                id: 's1',
                name: 'بيتزا كينج',
                category: 'restaurants',
              ),
            ),
          ),
        ),
      ),
    );
    await settle();
  }

  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
  }

  Future<void> tapTab(int i) async {
    await tester.tap(find.byKey(Key('store-tab-$i')));
    await settle();
  }

  /// Writes the rendered page to STORE_SHOT_DIR/name.png when that variable is set.
  Future<void> shoot(String name) async {
    final dir = Platform.environment['STORE_SHOT_DIR'];
    if (dir == null || dir.isEmpty) return;
    await tester.runAsync(() async {
      final boundary =
          _shot.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$dir/$name.png').writeAsBytes(data!.buffer.asUint8List());
    });
  }

  Future<void> finish() async {
    expect(tester.takeException(), isNull);
    SocketService.socket.dispose();
    await tester.pump(const Duration(seconds: 25));
  }
}
