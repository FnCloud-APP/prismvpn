import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_clash/services/v2board/api.dart';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/models.dart';

class Adapter implements HttpClientAdapter {
  final Object? body;
  Adapter(this.body);
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      'content-type': ['application/json'],
    },
  );
}

void main() {
  test('OSS supports base64 and multiple HTTPS domains', () {
    final config = PanelConfig.parse(
      base64Encode(
        utf8.encode(
          jsonEncode({
            'domain': ['https://one.test/', 'https://two.test'],
            'api_path': '/api/v1/',
            'revision': 7,
          }),
        ),
      ),
    );
    expect(config.domains, ['https://one.test', 'https://two.test']);
    expect(config.apiPath, 'api/v1');
    expect(config.revision, 7);
  });
  test('OSS accepts configured HTTP endpoints and rejects credentials', () {
    expect(
      PanelConfig.parse(
        '{"domain":["http://64.90.6.56:7908","http://70.39.203.230:8164"]}',
      ).domains,
      ['http://64.90.6.56:7908', 'http://70.39.203.230:8164'],
    );
    for (final url in [
      'file:///tmp/config',
      'https://user:pass@panel.test',
      'http://panel.test?token=x',
    ]) {
      expect(
        () => PanelConfig.parse(jsonEncode({'domain': url})),
        throwsA(isA<PanelFailure>()),
      );
    }
  });
  test('free periods are available and null periods are omitted', () {
    expect(PanelPlan.fromJson({'month_price': 0, 'year_price': null}).prices, {
      'month_price': 0,
    });
  });
  test('QR payment envelope survives API parsing', () async {
    final api = PanelApi(
      'https://panel.test',
      'api/v1',
      adapter: Adapter({'type': 0, 'data': 'weixin://test'}),
    );
    final result = await api.checkout('order', 1);
    expect(result.kind, PanelCheckoutKind.qr);
    expect(result.payload, 'weixin://test');
  });
  test('URL and free payment responses are distinct', () {
    expect(
      PanelCheckout.parse({'type': 1, 'data': 'https://pay.test'}).kind,
      PanelCheckoutKind.url,
    );
    expect(
      PanelCheckout.parse({'type': -1, 'data': true}).kind,
      PanelCheckoutKind.paid,
    );
  });
  test('false payment response never means paid', () {
    for (final response in [
      false,
      null,
      {'type': -1, 'data': false},
    ]) {
      expect(() => PanelCheckout.parse(response), throwsA(isA<PanelFailure>()));
    }
  });
  test(
    'subscription token cannot substitute for login authorization',
    () async {
      final api = PanelApi(
        'https://panel.test',
        'api/v1',
        adapter: Adapter({
          'data': {'token': 'subscription-only'},
        }),
      );
      await expectLater(
        api.login('u@test.com', 'password'),
        throwsA(isA<PanelFailure>()),
      );
    },
  );
  test('exhausted and expired subscriptions cannot connect', () {
    expect(
      const PanelSubscription(
        url: '',
        planName: 'p',
        planId: 1,
        total: 10,
        used: 10,
      ).usable,
      false,
    );
    expect(
      const PanelSubscription(
        url: '',
        planName: 'p',
        planId: 1,
        total: 10,
        expiresAt: 1,
      ).usable,
      false,
    );
    expect(
      const PanelSubscription(
        url: '',
        planName: 'p',
        planId: 1,
        total: 10,
      ).usable,
      true,
    );
  });
}
