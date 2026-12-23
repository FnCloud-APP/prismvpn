import 'dart:convert';

import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/benefits.dart';
import 'package:fl_clash/views/v2board/client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  for (final (flag, signedIn, enabled, visible) in const [
    (null, true, true, true),
    (true, true, true, true),
    (false, true, true, false),
    ('0', true, true, false),
    (true, false, true, false),
    (true, true, false, false),
  ]) {
    testWidgets(
      'dashboard check-in uses OSS $flag, login $signedIn and server $enabled',
      (tester) async {
        final controller = _Controller();
        final config = PanelConfig.parse(
          jsonEncode({
            'domain': 'https://panel.test',
            'ui_control': {'notice_popup': false, 'checkin_popup': ?flag},
          }),
        );
        when(() => controller.initialize()).thenAnswer((_) async {});
        when(
          () => controller.config,
        ).thenReturn(PanelConfig.parse(jsonEncode(config.toJson())));
        when(() => controller.session).thenReturn(
          signedIn
              ? const PanelSession(
                  'test@example.com',
                  'token',
                  'https://panel.test',
                )
              : null,
        );
        when(() => controller.benefitsStatus()).thenAnswer(
          (_) async => {
            'enabled': enabled,
            'min_mb': 10,
            'max_mb': 100,
            'today': '2026-12-23',
          },
        );
        await tester.pumpWidget(
          TestApp(
            overrides: [safeModeProvider.overrideWithValue(true)],
            child: V2BoardClient(
              controller: controller,
              child: const Scaffold(body: PanelHomeContent(checkinOnly: true)),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('每日签到'), visible ? findsOneWidget : findsNothing);
        if (!signedIn || flag == false || flag == '0') {
          expect(find.byType(PanelCheckinCard), findsNothing);
          verifyNever(() => controller.benefitsStatus());
        } else {
          verify(() => controller.benefitsStatus()).called(1);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
