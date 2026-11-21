import 'dart:async';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/services/v2board/notices.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Controller extends Mock implements PanelController {}

class _Storage implements PanelStorage {
  final data = <String, String>{};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }
}

void main() {
  test(
    'builds reminders from subscription, unpaid orders and open tickets',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await AppLocalizations.load(const Locale('en'));
      final controller = _Controller();
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      when(() => controller.session).thenReturn(
        const PanelSession('user@test.com', 'token', 'https://example.com'),
      );
      when(() => controller.notices()).thenAnswer((_) async => []);
      when(() => controller.refresh()).thenAnswer((_) async {});
      when(() => controller.subscription).thenReturn(
        PanelSubscription(
          url: '',
          planName: 'Basic',
          planId: 1,
          total: 100,
          used: 90,
          expiresAt: now + 86400,
        ),
      );
      when(() => controller.orders()).thenAnswer(
        (_) async => [
          const PanelOrder('pending', 'Basic', 'month_price', 100, 0),
          const PanelOrder('paid', 'Basic', 'month_price', 100, 3),
        ],
      );
      when(() => controller.tickets()).thenAnswer(
        (_) async => [
          {'id': 1, 'status': 0, 'subject': 'Question', 'updated_at': 5},
          {'id': 2, 'status': 1},
        ],
      );
      final store = PanelNotices(controller, _Storage());
      addTearDown(store.dispose);
      store.sessionChanged();
      await Future<void>.delayed(Duration.zero);
      expect(
        store.items.map((item) => item.sourceKey),
        containsAll(['order:pending', 'ticket:1:5']),
      );
      expect(store.items, hasLength(4));
      expect(store.unread, 4);
    },
  );
  test(
    'read state is local to an account and an updated notice is unread',
    () async {
      final controller = _Controller();
      final storage = _Storage();
      var session = const PanelSession(
        'a@example.com',
        'token',
        'https://example.com',
      );
      var notice = const PanelNotice(1, 'Notice', 'Body', 1, 1);
      when(() => controller.session).thenAnswer((_) => session);
      when(() => controller.notices()).thenAnswer((_) async => [notice]);
      final store = PanelNotices(controller, storage);
      addTearDown(store.dispose);
      store.sessionChanged();
      await Future<void>.delayed(Duration.zero);
      expect(store.unread, 1);
      await store.markRead(store.items);
      expect(store.unread, 0);
      notice = const PanelNotice(1, 'Notice', 'Updated', 1, 2);
      await store.refresh();
      expect(store.unread, 1);
      session = const PanelSession(
        'b@example.com',
        'token',
        'https://example.com',
      );
      store.sessionChanged();
      await Future<void>.delayed(Duration.zero);
      expect(store.unread, 1);
      await store.markRead(store.items);
      session = const PanelSession(
        'a@example.com',
        'token',
        'https://example.com',
      );
      notice = const PanelNotice(1, 'Notice', 'Body', 1, 1);
      store.sessionChanged();
      await Future<void>.delayed(Duration.zero);
      expect(store.unread, 0);
    },
  );

  test(
    'a response from a previous login cannot appear under a new account',
    () async {
      final controller = _Controller();
      final pending = Completer<List<PanelNotice>>();
      var session = const PanelSession(
        'a@example.com',
        'token',
        'https://example.com',
      );
      when(() => controller.session).thenAnswer((_) => session);
      when(() => controller.notices()).thenAnswer((_) => pending.future);
      final store = PanelNotices(controller, _Storage());
      addTearDown(store.dispose);
      store.sessionChanged();
      await Future<void>.delayed(Duration.zero);
      session = const PanelSession(
        'b@example.com',
        'token',
        'https://example.com',
      );
      when(() => controller.notices()).thenAnswer((_) async => []);
      store.sessionChanged();
      await Future<void>.delayed(Duration.zero);
      pending.complete([const PanelNotice(1, 'Old', 'Old', 1, 1)]);
      await Future<void>.delayed(Duration.zero);
      expect(store.items, isEmpty);
    },
  );
}
