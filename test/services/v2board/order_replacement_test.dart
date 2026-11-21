import 'dart:async';
import 'package:fl_clash/services/v2board/api.dart';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements PanelApi {}

class _Storage extends Mock implements PanelStorage {}

class _Vpn extends Mock implements PanelVpn {}

void main() {
  late _Api api;
  late PanelController controller;
  setUp(() {
    api = _Api();
    controller =
        PanelController(
            storage: _Storage(),
            loadConfig: () async => const PanelConfig(['https://panel.test']),
            vpn: _Vpn(),
            apiFactory: (_, _, _) => api,
          )
          ..config = const PanelConfig(['https://panel.test'])
          ..session = const PanelSession(
            'test@example.com',
            'token',
            'https://panel.test',
          );
    when(() => api.plans()).thenAnswer(
      (_) async => [
        const PanelPlan(1, 'Basic', 100, {'month_price': 1000}),
      ],
    );
    when(() => api.orders()).thenAnswer(
      (_) async => [
        const PanelOrder('old', 'Basic', 'month_price', 1000, 0),
        const PanelOrder('paid', 'Basic', 'month_price', 1000, 3),
      ],
    );
    when(() => api.orderStatus('old')).thenAnswer((_) async => 0);
    when(() => api.cancelOrder('old')).thenAnswer((_) async {});
    when(
      () => api.createOrder(1, 'month_price', any()),
    ).thenAnswer((_) async => 'new');
    when(
      () => api.checkCoupon(1, 'month_price', any()),
    ).thenAnswer((_) async {});
  });
  tearDown(() => controller.dispose());

  test(
    'validates coupon and cancels only pending orders before saving',
    () async {
      expect(await controller.createOrder(1, 'month_price', 'SAVE'), 'new');
      verifyInOrder([
        () => api.checkCoupon(1, 'month_price', 'SAVE'),
        () => api.orders(),
        () => api.orderStatus('old'),
        () => api.cancelOrder('old'),
        () => api.createOrder(1, 'month_price', 'SAVE'),
      ]);
      verifyNever(() => api.cancelOrder('paid'));
    },
  );
  test('invalid coupon leaves the old order intact', () async {
    when(
      () => api.checkCoupon(1, 'month_price', 'BAD'),
    ).thenThrow(const PanelFailure('couponPeriod'));
    await expectLater(
      controller.createOrder(1, 'month_price', 'BAD'),
      throwsA(isA<PanelFailure>()),
    );
    verifyNever(() => api.cancelOrder(any()));
    verifyNever(() => api.createOrder(any(), any(), any()));
  });
  test(
    'payment racing with replacement prevents cancellation and creation',
    () async {
      when(() => api.orderStatus('old')).thenAnswer((_) async => 3);
      await expectLater(
        controller.createOrder(1, 'month_price', ''),
        throwsA(isA<PanelFailure>()),
      );
      verifyNever(() => api.cancelOrder(any()));
      verifyNever(() => api.createOrder(any(), any(), any()));
    },
  );
  test('failed cancellation prevents creating another order', () async {
    when(() => api.cancelOrder('old')).thenThrow(const PanelFailure('network'));
    await expectLater(
      controller.createOrder(1, 'month_price', ''),
      throwsA(isA<PanelFailure>()),
    );
    verifyNever(() => api.createOrder(any(), any(), any()));
  });
  test('simultaneous creation cannot cancel each other', () async {
    final gate = Completer<List<PanelPlan>>();
    when(() => api.plans()).thenAnswer((_) => gate.future);
    final first = controller.createOrder(1, 'month_price', '');
    await expectLater(
      controller.createOrder(1, 'month_price', ''),
      throwsA(isA<PanelFailure>()),
    );
    gate.complete([
      const PanelPlan(1, 'Basic', 100, {'month_price': 1000}),
    ]);
    expect(await first, 'new');
    verify(() => api.createOrder(1, 'month_price', '')).called(1);
  });
}
