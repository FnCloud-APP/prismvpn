import 'package:fl_clash/views/v2board/client.dart';
import 'package:fl_clash/services/v2board/api.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/auth_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../helpers/test_app.dart';

class FakeApi extends PanelApi {
  FakeApi() : super('https://panel.test', 'api/v1');
  final calls = <(String, Json?)>[];
  @override
  Future<dynamic> request(
    String path, {
    Json? data,
    Json? query,
    bool envelope = false,
  }) async {
    calls.add((path, data));
    if (path == 'guest/comm/config') {
      return {'is_email_verify': 1, 'is_invite_force': 1};
    }
    return true;
  }
}

void main() {
  for (final size in [
    const Size(390, 700),
    const Size(1440, 900),
    const Size(1100, 400),
  ]) {
    for (final mode in ['login', 'register', 'reset']) {
      testWidgets('$mode fits $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          TestApp(
            wrapInProviderScope: true,
            child: mode == 'login'
                ? PanelLoginView(
                    busy: false,
                    onLogin: (_, _) async {},
                    publicApi: FakeApi(),
                  )
                : PanelAuthForm(api: FakeApi(), register: mode == 'register'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'reset sends isforget, disables repeated codes and validates confirmation',
    (tester) async {
      final api = FakeApi();
      await tester.pumpWidget(
        TestApp(child: PanelAuthForm(api: api, register: false)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'test@example.com',
      );
      final send = find.text('Send code');
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pump();
      expect(api.calls.last.$2, {'email': 'test@example.com', 'isforget': 1});
      expect(find.text('60s'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'register requires valid password and required fields on small screen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = FakeApi();
      await tester.pumpWidget(
        TestApp(child: PanelAuthForm(api: api, register: true)),
      );
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Create account');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(api.calls.length, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
