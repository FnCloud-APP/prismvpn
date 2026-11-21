import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:fl_clash/services/v2board/account_api.dart';
import 'package:fl_clash/services/v2board/api.dart';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final FutureOr<(int, Object)> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = await respond(options);
    return ResponseBody.fromString(
      jsonEncode(response.$2),
      response.$1,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }
}

class _Storage extends Mock implements PanelStorage {}

class _Vpn extends Mock implements PanelVpn {}

void main() {
  PanelController create(_Adapter adapter) {
    final storage = _Storage();
    final vpn = _Vpn();
    when(() => storage.write(any(), any())).thenAnswer((_) async {});
    when(() => vpn.clear()).thenAnswer((_) async {});
    final controller =
        PanelController(
            storage: storage,
            loadConfig: () async => const PanelConfig(['https://panel.test']),
            vpn: vpn,
            apiFactory: (domain, path, auth) =>
                PanelApi(domain, path, authorization: auth, adapter: adapter),
          )
          ..config = const PanelConfig(['https://panel.test'])
          ..session = const PanelSession(
            'user@example.com',
            'test-token',
            'https://panel.test',
          );
    addTearDown(controller.dispose);
    return controller;
  }

  test('benefits preserve pagination, raw auth and POST semantics', () async {
    final adapter = _Adapter(
      (_) => (
        200,
        {
          'data': {'current_page': 2, 'data': [], 'last_page': 3},
        },
      ),
    );
    final controller = create(adapter);
    expect((await controller.publicCoupons(2))['current_page'], 2);
    expect((await controller.planRecords(2))['data'], isEmpty);
    await controller.benefitsStatus();
    await controller.claimCheckin();
    await controller.updateReminders(expire: true, traffic: false);
    await controller.renewPeriod();
    expect(
      adapter.requests.every((r) => r.headers['Authorization'] == 'test-token'),
      isTrue,
    );
    expect(adapter.requests.first.queryParameters, {'page': 2});
    expect(adapter.requests[3].method, 'POST');
    expect(adapter.requests[4].data, {'remind_expire': 1, 'remind_traffic': 0});
    expect(adapter.requests.last.method, 'POST');
    expect(adapter.requests.last.data, isEmpty);
  });

  test('account mutations use correct methods, auth and cents', () async {
    final adapter = _Adapter((_) => (200, {'data': true}));
    final controller = create(adapter);
    await controller.createInvite();
    await controller.transferCommission(1234);
    await controller.withdrawCommission('alipay', 'account');
    await controller.createTicket('subject', 'body', 2);
    await controller.replyTicket(5, 'reply');
    await controller.closeTicket(5);
    expect(adapter.requests.map((r) => r.path), [
      'user/invite/save',
      'user/transfer',
      'user/ticket/withdraw',
      'user/ticket/save',
      'user/ticket/reply',
      'user/ticket/close',
    ]);
    expect(adapter.requests.first.method, 'GET');
    expect(adapter.requests[1].data, {'transfer_amount': 1234});
    expect(adapter.requests[2].data, {
      'withdraw_method': 'alipay',
      'withdraw_account': 'account',
    });
    expect(adapter.requests[3].data, {
      'subject': 'subject',
      'message': 'body',
      'level': 2,
    });
    for (final request in adapter.requests) {
      expect(request.headers['Authorization'], 'test-token');
    }
  });
  test(
    'gift fallback only on missing route, never invalid code or network failure',
    () async {
      for (final status in [404, 405, 500, 422]) {
        final adapter = _Adapter(
          (request) => request.path == 'user/redeemgiftcard'
              ? (status, {'message': 'error'})
              : (
                  200,
                  {
                    'data': {'success': true},
                  },
                ),
        );
        final controller = create(adapter);
        if (status == 404 || status == 405) {
          await controller.redeemGift(' CODE ');
          expect(adapter.requests.last.path, 'user/gift-card/redeem');
          expect(adapter.requests.last.data, {'code': 'CODE'});
        } else {
          await expectLater(
            controller.redeemGift('CODE'),
            throwsA(isA<PanelFailure>()),
          );
          expect(adapter.requests.length, 1);
        }
      }
    },
  );
  test(
    'document groups flatten with category and language; details keep HTML',
    () async {
      final adapter = _Adapter(
        (request) => request.queryParameters['id'] == null
            ? (
                200,
                {
                  'data': {
                    'Guide': [
                      {'id': 1, 'title': 'Connect'},
                    ],
                  },
                },
              )
            : (
                200,
                {
                  'data': {'id': 1, 'body': '<h1>Hello</h1>'},
                },
              ),
      );
      final controller = create(adapter);
      expect((await controller.documents('zh-CN')).single['category'], 'Guide');
      expect(adapter.requests.first.queryParameters, {'language': 'zh-CN'});
      expect((await controller.document(1, 'zh-CN'))['body'], '<h1>Hello</h1>');
    },
  );
  test(
    'commission pagination preserves server total and exact page parameter',
    () async {
      final adapter = _Adapter((_) => (200, {'data': [], 'total': 45}));
      final result = await create(adapter).inviteDetails(2);
      expect(result['total'], 45);
      expect(adapter.requests.single.queryParameters, {
        'current': 2,
        'page_size': 20,
      });
    },
  );
  test('deposit cancels pending order then sends integer cents', () async {
    final adapter = _Adapter(
      (request) => switch (request.path) {
        'user/order/fetch' => (
          200,
          {
            'data': [
              {'trade_no': 'old', 'status': 0},
            ],
          },
        ),
        'user/order/check' => (200, {'data': 0}),
        'user/order/cancel' => (200, {'data': true}),
        _ => (200, {'data': 'deposit-order'}),
      },
    );
    expect(await create(adapter).deposit(1234), 'deposit-order');
    expect(adapter.requests.last.data, {
      'plan_id': 0,
      'period': 'deposit',
      'deposit_amount': 1234,
    });
    expect(adapter.requests[2].path, 'user/order/cancel');
  });
  test(
    'changing password uses original values and clears the old session',
    () async {
      final adapter = _Adapter((_) => (200, {'data': true}));
      final controller = create(adapter);
      await controller.changePassword(' old ', 'new-password');
      expect(adapter.requests.single.data, {
        'old_password': ' old ',
        'new_password': 'new-password',
      });
      expect(controller.session, isNull);
    },
  );
  test(
    'invalidating session prevents an old account response being shown',
    () async {
      final response = Completer<(int, Object)>();
      final controller = create(_Adapter((_) => response.future));
      final pending = controller.inviteInfo();
      final expectation = expectLater(pending, throwsA(isA<PanelFailure>()));
      await controller.logout();
      response.complete((
        200,
        {
          'data': {
            'stat': [1, 2, 3],
          },
        },
      ));
      await expectation;
    },
  );
  test('money parses decimal strings without floating point rounding', () {
    expect(panelAmountCents('0.29'), 29);
    expect(panelAmountCents('12.3'), 1230);
    for (final invalid in ['0', '-1', '1.001', 'NaN', '1e3', '']) {
      expect(panelAmountCents(invalid), isNull);
    }
  });
}
