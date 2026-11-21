import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'models.dart';

class PanelApi {
  final Dio _dio;
  PanelApi(
    String domain,
    String apiPath, {
    String? authorization,
    HttpClientAdapter? adapter,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl:
               '${domain.replaceFirst(RegExp(r'/+$'), '')}/${apiPath.replaceAll(RegExp(r'^/+|/+$'), '')}/',
           headers: {
             'Accept': 'application/json',
             'Authorization': ?authorization,
           },
           connectTimeout: const Duration(seconds: 12),
           receiveTimeout: const Duration(seconds: 20),
           sendTimeout: const Duration(seconds: 15),
           followRedirects: false,
           validateStatus: (_) => true,
         ),
       ) {
    _dio.httpClientAdapter =
        adapter ??
        IOHttpClientAdapter(
          createHttpClient: () => HttpClient()..findProxy = (_) => 'DIRECT',
        );
  }

  Future<dynamic> request(
    String path, {
    Json? data,
    Json? query,
    bool envelope = false,
  }) async {
    Response<dynamic> response;
    try {
      response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: data == null ? 'GET' : 'POST'),
      );
    } on DioException {
      throw const PanelFailure('network');
    }
    final status = response.statusCode ?? 0;
    final body = response.data;
    if (status < 200 || status >= 300) {
      final rawMessage = objectOf(body)['message'];
      throw PanelFailure(
        'request',
        statusCode: status,
        message: rawMessage is String ? rawMessage : null,
        unauthorized: status == 401 || status == 403,
      );
    }
    if (envelope) return body;
    if (body is! Map || !body.containsKey('data')) {
      throw const PanelFailure('invalidResponse');
    }
    return body['data'];
  }

  Future<String> login(String email, String password) async {
    final data = objectOf(
      await request(
        'passport/auth/login',
        data: {'email': email, 'password': password},
      ),
    );
    final auth = data['auth_data'];
    if (auth is! String ||
        auth.trim().isEmpty ||
        ['null', 'undefined'].contains(auth)) {
      throw const PanelFailure('invalidResponse');
    }
    return auth;
  }

  Future<PanelSubscription> subscription() async =>
      PanelSubscription.fromJson(objectOf(await request('user/getSubscribe')));
  Future<List<PanelPlan>> plans() async {
    final data = await request('user/plan/fetch');
    if (data is! List) throw const PanelFailure('invalidResponse');
    return data.map((e) => PanelPlan.fromJson(objectOf(e))).toList();
  }

  Future<List<PanelNotice>> notices() async {
    final data = await request('user/notice/fetch', query: {'pageSize': 100});
    if (data is! List) throw const PanelFailure('invalidResponse');
    return data.map((entry) => PanelNotice.fromJson(objectOf(entry))).toList();
  }

  Future<List<Json>> tickets() async {
    final data = await request('user/ticket/fetch');
    if (data is! List) throw const PanelFailure('invalidResponse');
    return data.map(objectOf).toList();
  }

  Future<List<PanelOrder>> orders() async {
    final data = await request('user/order/fetch');
    if (data is! List) throw const PanelFailure('invalidResponse');
    return data.map((e) => PanelOrder.fromJson(objectOf(e))).toList();
  }

  Future<void> checkCoupon(int planId, String period, String code) async {
    final coupon = objectOf(
      await request(
        'user/coupon/check',
        data: {'plan_id': planId, 'period': period, 'code': code.trim()},
      ),
    );
    if (coupon.isEmpty) throw const PanelFailure('invalidResponse');
    final periods = coupon['limit_period'];
    if (periods is List && periods.isNotEmpty && !periods.contains(period)) {
      throw const PanelFailure('couponPeriod');
    }
  }

  Future<String> createOrder(int planId, String period, String coupon) async {
    final data = await request(
      'user/order/save',
      data: {
        'plan_id': planId,
        'period': period,
        if (coupon.trim().isNotEmpty) 'coupon_code': coupon.trim(),
      },
    );
    if (data is! String || data.isEmpty) {
      throw const PanelFailure('invalidResponse');
    }
    return data;
  }

  Future<PanelOrder> order(String tradeNo) async => PanelOrder.fromJson(
    objectOf(await request('user/order/detail', query: {'trade_no': tradeNo})),
  );
  Future<List<PanelPaymentMethod>> paymentMethods() async {
    final data = await request('user/order/getPaymentMethod');
    if (data is! List) throw const PanelFailure('invalidResponse');
    return data.map((e) => PanelPaymentMethod.fromJson(objectOf(e))).toList();
  }

  Future<PanelCheckout> checkout(String tradeNo, int method) async =>
      PanelCheckout.parse(
        await request(
          'user/order/checkout',
          data: {'trade_no': tradeNo, 'method': method},
          envelope: true,
        ),
      );
  Future<int> orderStatus(String tradeNo) async {
    final data = await request(
      'user/order/check',
      query: {'trade_no': tradeNo},
    );
    final status = int.tryParse('$data');
    if (status == null || status < 0 || status > 4) {
      throw const PanelFailure('invalidResponse');
    }
    return status;
  }

  Future<void> cancelOrder(String tradeNo) async {
    if (await request('user/order/cancel', data: {'trade_no': tradeNo}) !=
        true) {
      throw const PanelFailure('request');
    }
  }
}
