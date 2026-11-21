import 'dart:convert';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/views/v2board/market.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shop URL stays HTTPS and removes the legacy API suffix', () {
    expect(
      parseMarketUrl('https://shop.fnyun.us/api/v1/')?.toString(),
      'https://shop.fnyun.us',
    );
    expect(parseMarketUrl('http://shop.fnyun.us'), isNull);
    expect(parseMarketUrl('https://user:secret@shop.fnyun.us'), isNull);
    expect(parseMarketUrl('https://shop.fnyun.us/?next=other'), isNull);
  });
  test(
    'checkout HTTPS and approved payment apps are allowed; insecure schemes are blocked',
    () {
      expect(
        marketNavigation(Uri.parse('https://pay.example.com/checkout')),
        MarketNavigation.web,
      );
      expect(
        marketNavigation(Uri.parse('alipays://platformapi/startapp')),
        MarketNavigation.externalApp,
      );
      expect(
        marketNavigation(Uri.parse('weixin://wap/pay')),
        MarketNavigation.externalApp,
      );
      expect(
        marketNavigation(Uri.parse('http://pay.example.com/checkout')),
        MarketNavigation.blocked,
      );
      expect(
        marketNavigation(Uri.parse('file:///private/test')),
        MarketNavigation.blocked,
      );
    },
  );
  test('OSS keeps the independent shop address when cached', () {
    final config = PanelConfig.parse(
      '{"domain":"https://panel.example.com","shop_url":"https://shop.fnyun.us"}',
    );
    expect(
      PanelConfig.parse(jsonEncode(config.toJson())).update['shop_url'],
      'https://shop.fnyun.us',
    );
  });
}
