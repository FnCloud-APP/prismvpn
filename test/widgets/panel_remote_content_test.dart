import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/remote_content.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  testWidgets(
    'dashboard footer suppresses welcome content and keeps the plan',
    (tester) async {
      final controller = _Controller();
      when(() => controller.config).thenReturn(
        const PanelConfig(
          ['https://example.com'],
          announcement: 'Welcome message',
          update: {
            'home_notices': [
              {'type': 'marquee', 'content': 'Welcome message'},
            ],
          },
        ),
      );
      when(() => controller.subscription).thenReturn(
        const PanelSubscription(
          url: '',
          planName: 'Plan footer',
          total: 10737418240,
          used: 1073741824,
        ),
      );
      await tester.pumpWidget(
        TestApp(
          child: Scaffold(
            body: PanelRemoteHome(controller: controller, showNotices: false),
          ),
        ),
      );
      expect(find.text('Welcome message'), findsNothing);
      expect(find.text('Plan footer'), findsOneWidget);
      expect(find.textContaining('9.00 GB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('home hero none retains announcement and hides image banners', (
    tester,
  ) async {
    final controller = _Controller();
    when(() => controller.config).thenReturn(
      const PanelConfig(
        ['https://example.com'],
        update: {
          'ui_control': {'home_hero': 'none'},
          'home_notices': [
            {
              'type': 'marquee',
              'platform': 'all',
              'content': 'Welcome to PrismVPN',
            },
          ],
          'home_banners': [
            {
              'type': 'image',
              'image': 'https://example.com/banner.png',
              'width': 400,
              'height': 200,
            },
          ],
        },
      ),
    );
    await tester.pumpWidget(
      TestApp(
        child: Scaffold(body: PanelRemoteHome(controller: controller)),
      ),
    );
    expect(find.text('Welcome to PrismVPN'), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
  testWidgets('plan hero displays real subscription usage', (tester) async {
    final controller = _Controller();
    when(() => controller.config).thenReturn(
      const PanelConfig(
        ['https://example.com'],
        update: {
          'ui_control': {'home_hero': 'none'},
        },
      ),
    );
    when(() => controller.subscription).thenReturn(
      const PanelSubscription(
        url: '',
        planName: 'My plan',
        total: 10737418240,
        used: 1073741824,
      ),
    );
    await tester.pumpWidget(
      TestApp(
        child: Scaffold(body: PanelRemoteHome(controller: controller)),
      ),
    );
    expect(find.text('My plan'), findsOneWidget);
    expect(find.textContaining('9.00 GB'), findsOneWidget);
    expect(find.textContaining('No expiry'), findsOneWidget);
    expect(find.text('1.0 / 10.0 GB'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      .1,
    );
  });
  testWidgets('all ecosystem categories render at narrow width', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = _Controller();
    when(() => controller.config).thenReturn(
      const PanelConfig(
        ['https://example.com'],
        update: {
          'more_conf': {
            'categories': [
              {
                'title': 'AI tools',
                'apps': [
                  {'name': 'ChatGPT', 'url': 'https://chatgpt.com'},
                ],
              },
              {
                'title': 'Media',
                'apps': [
                  {'name': 'YouTube', 'url': 'https://youtube.com'},
                ],
              },
            ],
          },
        },
      ),
    );
    await tester.pumpWidget(
      TestApp(
        wrapInProviderScope: true,
        child: PanelEcosystemPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('AI tools'), findsOneWidget);
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.text('Media'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
