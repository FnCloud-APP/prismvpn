import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:fl_clash/common/app_localizations.dart';
import 'config.dart';
import 'controller.dart';
import 'models.dart';

class PanelNotices extends ChangeNotifier {
  PanelNotices(this.controller, this.storage);
  final PanelController controller;
  final PanelStorage storage;
  List<PanelNotice> items = const [];
  Set<String> _read = {};
  String? _identity;
  int _generation = 0;
  bool _disposed = false;
  bool loading = false;
  Object? error;
  Future<void> _writes = Future.value();
  int get unread => items.where((item) => !_read.contains(item.readKey)).length;
  bool isRead(PanelNotice item) => _read.contains(item.readKey);
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void sessionChanged() {
    final session = controller.session;
    final identity = session == null
        ? null
        : sha256
              .convert(utf8.encode('${session.domain}\n${session.email}'))
              .toString();
    if (identity == _identity) return;
    _identity = identity;
    final generation = ++_generation;
    items = const [];
    _read = {};
    error = null;
    loading = false;
    _notify();
    if (identity != null) _load(identity, generation);
  }

  Future<void> _load(String identity, int generation) async {
    try {
      final raw = await storage.read('notice-read-$identity');
      if (generation != _generation || _disposed) return;
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is List) _read = decoded.whereType<String>().toSet();
      }
    } catch (_) {}
    if (generation == _generation && !_disposed) await refresh();
  }

  Future<void> refresh() async {
    if (_identity == null || loading) return;
    final generation = _generation;
    loading = true;
    error = null;
    _notify();
    try {
      Future<T?> fetch<T>(Future<T> Function() work) async {
        try {
          return await work();
        } catch (exception) {
          if (generation == _generation && !_disposed) error ??= exception;
          return null;
        }
      }

      final noticesFuture = fetch<List<PanelNotice>>(controller.notices);
      final subscriptionFuture = fetch<bool>(() async {
        await controller.refresh();
        return true;
      });
      final ordersFuture = fetch<List<PanelOrder>>(controller.orders);
      final ticketsFuture = fetch<List<Json>>(controller.tickets);
      final result =
          await noticesFuture ??
          items.where((item) => item.sourceKey == null).toList();
      await subscriptionFuture;
      final orders = await ordersFuture ?? const <PanelOrder>[];
      final tickets = await ticketsFuture ?? const <Json>[];
      if (generation != _generation || _disposed) return;
      final subscription = controller.subscription;
      final reminders = <PanelNotice>[];
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (subscription != null && subscription.hasPlan) {
        final expiry = subscription.expiresAt;
        if (expiry != null && expiry > 0 && expiry - now <= 7 * 86400) {
          final strings = currentAppLocalizations;
          final isExpired = expiry <= now;
          reminders.add(
            PanelNotice(
              -1,
              isExpired ? strings.v2Expired : strings.v2ExpiryReminder,
              '${subscription.planName} · ${DateTime.fromMillisecondsSinceEpoch(expiry * 1000).toLocal().toString().split(' ').first}',
              now,
              now,
              sourceKey: 'expiry:$expiry:$isExpired',
            ),
          );
        }
        if (subscription.total > 0 &&
            subscription.used * 5 >= subscription.total * 4) {
          final strings = currentAppLocalizations;
          final remaining = (subscription.total - subscription.used).clamp(
            0,
            subscription.total,
          );
          final depleted = remaining == 0;
          reminders.add(
            PanelNotice(
              -2,
              strings.v2LowTraffic,
              '${strings.v2Remaining} ${(remaining / 1073741824).toStringAsFixed(2)} GB',
              now,
              now,
              sourceKey:
                  'traffic:${subscription.planId}:${subscription.expiresAt}:$depleted',
            ),
          );
        }
      }
      for (final order in orders.where(
        (order) => order.status == 0 && order.tradeNo.isNotEmpty,
      )) {
        final strings = currentAppLocalizations;
        reminders.add(
          PanelNotice(
            -3,
            strings.v2PendingOrder,
            '${order.planName} · ${order.tradeNo}',
            now,
            now,
            sourceKey: 'order:${order.tradeNo}',
          ),
        );
      }
      for (final ticket in tickets.where(
        (ticket) =>
            ticket.containsKey('status') &&
            numberOf(ticket['status']) == 0 &&
            numberOf(ticket['id']) > 0,
      )) {
        final strings = currentAppLocalizations;
        final id = numberOf(ticket['id']);
        final updated = numberOf(ticket['updated_at']);
        reminders.add(
          PanelNotice(
            -4,
            '${strings.v2ActiveTicket} #$id',
            ticket['subject']?.toString() ?? '',
            updated,
            updated,
            sourceKey: 'ticket:$id:$updated',
          ),
        );
      }
      items = [...reminders, ...result];
    } catch (exception) {
      if (generation == _generation && !_disposed) error = exception;
    } finally {
      if (generation == _generation && !_disposed) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> markRead(Iterable<PanelNotice> notices) async {
    final identity = _identity;
    if (identity == null) return;
    final generation = _generation;
    final keys = notices.map((notice) => notice.readKey).toSet();
    final operation = _writes.then((_) async {
      if (_disposed || generation != _generation) return;
      final next = {..._read, ...keys};
      await storage.write('notice-read-$identity', jsonEncode(next.toList()));
      if (_disposed || generation != _generation) return;
      _read = next;
      _notify();
    });
    _writes = operation.catchError((Object _) {});
    return operation;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
