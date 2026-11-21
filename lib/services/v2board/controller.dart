import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'account_api.dart';
import 'config.dart';
import 'models.dart';

abstract interface class PanelVpn {
  Future<void> importSubscription(
    String url,
    String email,
    void Function() check,
  );
  Future<void> connect(void Function() check);
  Future<void> disconnect();
  Future<void> clear();
}

typedef PanelApiFactory =
    PanelApi Function(String domain, String path, String? auth);

class PanelController extends ChangeNotifier {
  final PanelStorage storage;
  final Future<PanelConfig> Function() loadConfig;
  final PanelVpn vpn;
  final PanelApiFactory apiFactory;
  final Future<void> Function(Duration) wait;
  PanelConfig? config;
  PanelSession? session;
  PanelSubscription? subscription;
  String? domain;
  bool initialized = false;
  bool _disposed = false;
  int _epoch = 0;
  Future<void> _writes = Future.value();
  Future<void>? _syncing;
  int? _syncEpoch;
  bool _creatingOrder = false;

  PanelController({
    required this.storage,
    required this.loadConfig,
    required this.vpn,
    PanelApiFactory? apiFactory,
    Future<void> Function(Duration)? wait,
  }) : apiFactory =
           apiFactory ??
           ((domain, path, auth) =>
               PanelApi(domain, path, authorization: auth)),
       wait = wait ?? Future<void>.delayed;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _check(int epoch) {
    if (_disposed || epoch != _epoch) {
      throw const PanelFailure('sessionChanged');
    }
  }

  Future<void> _saveSession(PanelSession? value) {
    final write = _writes.then(
      (_) => storage.write(
        'session',
        value == null ? null : jsonEncode(value.toJson()),
      ),
    );
    _writes = write.catchError((Object _) {});
    return write;
  }

  Future<void> initialize() async {
    final epoch = ++_epoch;
    final settings = await loadConfig();
    _check(epoch);
    config = settings;
    PanelSession? saved;
    try {
      saved = PanelSession.parse(
        jsonDecode(await storage.read('session') ?? 'null'),
      );
    } catch (_) {}
    _check(epoch);
    domain = settings.domains.contains(saved?.domain)
        ? saved!.domain
        : settings.domains.first;
    session = settings.domains.contains(saved?.domain) ? saved : null;
    if (saved != null && session == null) {
      await _saveSession(null);
      await vpn.clear();
      _check(epoch);
    }
    initialized = true;
    _notify();
    if (session != null) await refresh();
  }

  Future<void> login(String email, String password) async {
    if (config == null) throw const PanelFailure('configuration');
    final epoch = ++_epoch;
    final settings = config!;
    PanelFailure? networkError;
    for (final candidate in settings.domains) {
      _check(epoch);
      try {
        final token = await apiFactory(
          candidate,
          settings.apiPath,
          null,
        ).login(email.trim(), password);
        _check(epoch);
        final next = PanelSession(email.trim(), token, candidate);
        await _saveSession(next);
        _check(epoch);
        domain = candidate;
        session = next;
        subscription = null;
        _notify();
        return;
      } on PanelFailure catch (error) {
        if (error.code != 'network') rethrow;
        networkError = error;
      }
    }
    throw networkError ?? const PanelFailure('network');
  }

  Future<T> _request<T>(Future<T> Function(PanelApi) operation) async {
    final identity = session;
    if (identity == null || config == null) {
      throw const PanelFailure('sessionChanged');
    }
    final epoch = _epoch;
    try {
      final result = await operation(
        apiFactory(identity.domain, config!.apiPath, identity.authorization),
      );
      _check(epoch);
      return result;
    } on PanelFailure catch (error) {
      _check(epoch);
      if (error.unauthorized) await logout();
      rethrow;
    }
  }

  Future<void> refresh() async {
    final epoch = _epoch;
    final latest = await _request((api) => api.subscription());
    _check(epoch);
    subscription = latest;
    _notify();
  }

  Future<Json> benefitsStatus() => _request(
    (api) async => objectOf(await api.request('user/benefits/status')),
  );

  Future<Json> claimCheckin() => _request(
    (api) async =>
        objectOf(await api.request('user/benefits/checkin', data: {})),
  );

  Future<Json> publicCoupons(int page) => _request(
    (api) async => objectOf(
      await api.request('user/benefits/coupons', query: {'page': page}),
    ),
  );

  Future<Json> planRecords(int page) => _request(
    (api) async => objectOf(
      await api.request('user/benefits/records', query: {'page': page}),
    ),
  );

  Future<void> updateReminders({required bool expire, required bool traffic}) =>
      _request((api) async {
        await api.request(
          'user/update',
          data: {
            'remind_expire': expire ? 1 : 0,
            'remind_traffic': traffic ? 1 : 0,
          },
        );
      });

  Future<void> renewPeriod() => _request((api) async {
    await api.request('user/newPeriod', data: {});
  });

  Future<Json> userInfo() =>
      _request((api) async => objectOf(await api.request('user/info')));

  Future<List<PanelPlan>> plans() => _request((api) => api.plans());
  Future<List<PanelNotice>> notices() => _request((api) => api.notices());
  Future<List<Json>> tickets() => _request((api) => api.tickets());
  Future<List<PanelOrder>> orders() => _request((api) => api.orders());
  Future<PanelOrder> order(String tradeNo) =>
      _request((api) => api.order(tradeNo));
  Future<List<PanelPaymentMethod>> paymentMethods() =>
      _request((api) => api.paymentMethods());
  Future<String> createOrder(int planId, String period, String coupon) async {
    if (_creatingOrder) throw const PanelFailure('request');
    _creatingOrder = true;
    final epoch = _epoch;
    try {
      return await _request((api) async {
        final plans = await api.plans();
        _check(epoch);
        if (!plans.any(
          (plan) => plan.id == planId && plan.prices.containsKey(period),
        )) {
          throw const PanelFailure('invalidResponse');
        }
        if (coupon.trim().isNotEmpty) {
          await api.checkCoupon(planId, period, coupon);
          _check(epoch);
        }
        await _cancelPendingOrders(api, epoch);
        return api.createOrder(planId, period, coupon);
      });
    } finally {
      _creatingOrder = false;
    }
  }

  Future<void> _cancelPendingOrders(PanelApi api, int epoch) async {
    final previous = await api.orders();
    _check(epoch);
    if (previous.any((order) => order.status == 1)) {
      throw const PanelFailure('provisioning');
    }
    for (final order in previous.where((order) => order.status == 0)) {
      final status = await api.orderStatus(order.tradeNo);
      _check(epoch);
      if (status == 1 || status == 3) {
        throw const PanelFailure('orderChanged');
      }
      if (status == 0) {
        await api.cancelOrder(order.tradeNo);
        _check(epoch);
      }
    }
    _check(epoch);
  }

  Future<String> deposit(int cents) async {
    if (cents <= 0 || cents >= 9999999 || _creatingOrder) {
      throw const PanelFailure('request');
    }
    _creatingOrder = true;
    final epoch = _epoch;
    try {
      return await _request((api) async {
        await _cancelPendingOrders(api, epoch);
        final result = await api.request(
          'user/order/save',
          data: {'plan_id': 0, 'period': 'deposit', 'deposit_amount': cents},
        );
        if (result is! String || result.isEmpty) {
          throw const PanelFailure('invalidResponse');
        }
        return result;
      });
    } finally {
      _creatingOrder = false;
    }
  }

  Future<Json> accountConfig() =>
      _request((api) async => objectOf(await api.request('user/comm/config')));
  Future<Json> inviteInfo() =>
      _request((api) async => objectOf(await api.request('user/invite/fetch')));
  Future<Json> inviteDetails(int page) => _request(
    (api) async => objectOf(
      await api.request(
        'user/invite/details',
        query: {'current': page, 'page_size': 20},
        envelope: true,
      ),
    ),
  );
  Future<void> createInvite() =>
      _request((api) => api.accountMutation('user/invite/save'));
  Future<void> transferCommission(int cents) => _request(
    (api) =>
        api.accountMutation('user/transfer', data: {'transfer_amount': cents}),
  );
  Future<void> withdrawCommission(String method, String account) => _request(
    (api) => api.accountMutation(
      'user/ticket/withdraw',
      data: {'withdraw_method': method, 'withdraw_account': account},
    ),
  );
  Future<void> redeemGift(String code) =>
      _request((api) => api.redeemGift(code));
  Future<List<Json>> documents(String language) =>
      _request((api) => api.documents(language));
  Future<Json> document(int id, String language) => _request(
    (api) async => objectOf(
      await api.request(
        'user/knowledge/fetch',
        query: {'id': id, 'language': language},
      ),
    ),
  );
  Future<List<Json>> trafficLog() =>
      _request((api) => api.accountList('user/stat/getTrafficLog'));
  Future<Json> ticket(int id) => _request(
    (api) async =>
        objectOf(await api.request('user/ticket/fetch', query: {'id': id})),
  );
  Future<void> createTicket(String subject, String message, int level) =>
      _request(
        (api) => api.accountMutation(
          'user/ticket/save',
          data: {'subject': subject, 'message': message, 'level': level},
        ),
      );
  Future<void> replyTicket(int id, String message) => _request(
    (api) => api.accountMutation(
      'user/ticket/reply',
      data: {'id': id, 'message': message},
    ),
  );
  Future<void> closeTicket(int id) => _request(
    (api) => api.accountMutation('user/ticket/close', data: {'id': id}),
  );
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final epoch = _epoch;
    await _request(
      (api) => api.accountMutation(
        'user/changePassword',
        data: {'old_password': oldPassword, 'new_password': newPassword},
      ),
    );
    _check(epoch);
    await logout();
  }

  Future<PanelCheckout> checkout(String tradeNo, int method) =>
      _request((api) => api.checkout(tradeNo, method));
  Future<int> orderStatus(String tradeNo) =>
      _request((api) => api.orderStatus(tradeNo));
  Future<void> cancelOrder(String tradeNo) =>
      _request((api) => api.cancelOrder(tradeNo));

  Future<void> sync() async {
    final epoch = _epoch;
    if (_syncing != null && _syncEpoch == epoch) return _syncing;
    final future = _sync(epoch);
    _syncEpoch = epoch;
    _syncing = future;
    try {
      await future;
    } finally {
      if (identical(_syncing, future)) _syncing = null;
    }
  }

  Future<void> _sync(int epoch) async {
    await refresh();
    _check(epoch);
    final sub = subscription!;
    if (!sub.usable) throw const PanelFailure('subscriptionUnavailable');
    final uri = Uri.tryParse(sub.url);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const PanelFailure('invalidSubscription');
    }
    await vpn.importSubscription(sub.url, session!.email, () => _check(epoch));
    _check(epoch);
  }

  Future<void> connect() async {
    final epoch = _epoch;
    await sync();
    _check(epoch);
    await vpn.connect(() => _check(epoch));
    _check(epoch);
  }

  Future<void> disconnect() => vpn.disconnect();

  Future<void> completeOrder(String tradeNo) async {
    final epoch = _epoch;
    for (var attempt = 0; attempt < 20; attempt++) {
      _check(epoch);
      final status = await orderStatus(tradeNo);
      if (status == 3) {
        final paidOrder = await order(tradeNo);
        _check(epoch);
        if (paidOrder.period == 'deposit') {
          await refresh();
          return;
        }
        // An in-flight pre-payment refresh must finish before the fresh import.
        try {
          await _syncing;
        } catch (_) {}
        _check(epoch);
        await sync();
        return;
      }
      if (status == 2 || status == 4) throw const PanelFailure('orderClosed');
      if (attempt < 19) await wait(const Duration(seconds: 3));
    }
    throw const PanelFailure('provisioning');
  }

  Future<void> logout() async {
    ++_epoch;
    session = null;
    subscription = null;
    _notify();
    await _saveSession(null);
    await vpn.clear();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_epoch;
    super.dispose();
  }
}
