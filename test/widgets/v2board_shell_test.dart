import 'dart:async';

import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/views/v2board/client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_app.dart';

class _Storage extends Mock implements PanelStorage {}

class _Vpn extends Mock implements PanelVpn {}

void main() {
  testWidgets('account login opens above home and can return to it', (
    tester,
  ) async {
    final storage = _Storage();
    when(() => storage.read('session')).thenAnswer((_) async => null);
    final controller = PanelController(
      storage: storage,
      loadConfig: () async => const PanelConfig(['https://example.com']),
      vpn: _Vpn(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ProviderScope(
          child: V2BoardClient(
            controller: controller,
            child: TestApp(
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => const PanelAccountView(),
                      ),
                    ),
                    child: const Text('Open account'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open account'));
    await tester.pumpAndSettle();
    expect(find.byType(PanelLoginView), findsOneWidget);
    expect(tester.takeException(), isNull);
    final context = tester.element(find.byType(PanelLoginView));
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    expect(find.text('Open account'), findsOneWidget);
  });

  testWidgets('OSS loading and failure do not replace the original home', (
    tester,
  ) async {
    final config = Completer<PanelConfig>();
    final controller = PanelController(
      storage: _Storage(),
      loadConfig: () => config.future,
      vpn: _Vpn(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: TestApp(
          child: V2BoardClient(
            controller: controller,
            child: const Text('Original home'),
          ),
        ),
      ),
    );
    expect(find.text('Original home'), findsOneWidget);
    expect(find.byType(PanelLoginView), findsNothing);
    config.completeError(StateError('offline'));
    await tester.pump();
    expect(find.text('Original home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
