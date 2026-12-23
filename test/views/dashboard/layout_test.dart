import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

void main() {
  test('the window picks the density', () {
    DashboardDensity of(double width, double height) =>
        DashboardDensity.of(Size(width, height));

    expect(of(1220, 900), DashboardDensity.standard);
    expect(of(1220, 824), DashboardDensity.standard);
    expect(of(1220, 823), DashboardDensity.compact);
    expect(of(1220, 500), DashboardDensity.compact);
    expect(of(1039, 900), DashboardDensity.compact);
    expect(of(860, 900), DashboardDensity.compact);
    expect(of(859, 900), DashboardDensity.standard);
    expect(of(640, 900), DashboardDensity.standard);
    expect(of(640, 823), DashboardDensity.compact);
    expect(of(639, 900), DashboardDensity.mobile);
    expect(dashboardColumnsOf(860), 4);
    expect(dashboardColumnsOf(859), 2);
  });

  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [profilesProvider.overrideWith(TestProfiles.new)],
    );
    globalState.container = container;
    container.listen(groupsProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  Future<void> pumpDashboard(
    WidgetTester tester,
    Size size, {
    SupportPlatform platform = SupportPlatform.MacOS,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    container.read(viewSizeProvider.notifier).value = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(child: DashboardView(platform: platform)),
      ),
    );
    await tester.pump();
    final advanced = find.byTooltip(currentAppLocalizations.advancedConfig);
    if (advanced.evaluate().isNotEmpty) {
      await tester.tap(advanced);
      await tester.pump();
    }
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  }

  Rect rectOf(WidgetTester tester, Type type) =>
      tester.getRect(find.byType(type).first);

  for (final size in const [
    Size(1220, 900),
    Size(1040, 620),
    Size(860, 640),
    Size(800, 900),
    Size(640, 640),
    Size(2200, 1000),
  ]) {
    testWidgets('advanced controls and rates stay aligned at $size', (
      tester,
    ) async {
      await pumpDashboard(tester, size);
      final viewport = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      if (size.width < 740) {
        viewport.jumpTo(250);
        await tester.pump();
      }
      final current = rectOf(tester, CurrentOutboundCard);
      final rates = find.byType(SpeedCard);
      expect(rates, findsNWidgets(2));
      final first = tester.getRect(rates.first);
      final last = tester.getRect(rates.last);
      final mode = tester.getRect(
        find.byKey(const ValueKey('prism-outbound-modes')),
      );
      final controls = rectOf(tester, NetworkTakeoverControls);
      final toggles = find.byType(NetworkTakeoverTile);
      expect(toggles, findsNWidgets(2));
      final profile = rectOf(tester, ProfilesCard);
      final ip = rectOf(tester, IntranetIpCard);
      final services = rectOf(tester, ServiceStatusCard);
      expect(controls.left, closeTo(mode.left, .01));
      expect(controls.right, closeTo(mode.right, .01));
      expect(controls.top, greaterThan(mode.bottom));
      expect(first.top, greaterThan(controls.bottom));
      expect(first.top, greaterThan(current.bottom));
      expect(first.top, last.top);
      expect(last.left, greaterThan(first.right));
      expect(ip.top, greaterThan(last.bottom));
      expect(profile.top, ip.top);
      expect(profile.left, greaterThan(ip.right));
      expect(profile.width, lessThanOrEqualTo(440));
      if (size.width >= 740) {
        expect(current.right, lessThan(mode.left));
      } else {
        expect(current.top, greaterThan(controls.bottom));
      }
      if (size.width >= 860) {
        expect(services.top, ip.top);
        expect(services.left, greaterThan(profile.right));
      } else {
        expect(services.top, greaterThan(ip.bottom));
        expect(services.width, closeTo(profile.right - ip.left, .01));
      }
      for (final card in [
        MemoryInfo,
        ConnectionsTableCard,
        ProxyGroupsCard,
        ConnectionStatsCard,
        ProxyGroupsSummaryCard,
      ]) {
        expect(find.byType(card), findsNothing);
      }
      expect(tester.takeException(), isNull);
      await teardown(tester);
    });
  }

  testWidgets('resize uses the available width before providers catch up', (
    tester,
  ) async {
    await pumpDashboard(tester, const Size(1150, 880));
    tester.view.physicalSize = const Size(760, 820);
    await tester.pump();
    final rates = find.byType(SpeedCard);
    expect(
      tester.getTopLeft(rates.last).dx,
      greaterThan(tester.getTopRight(rates.first).dx),
    );
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(find.byKey(const ValueKey('prism-outbound-modes')), findsOneWidget);
    expect(find.byType(OutboundModeBar), findsNothing);
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('larger text grows the box of every line', (tester) async {
    container.listen(localIpProvider, (_, _) {});
    container.read(localIpProvider.notifier).value = '192.168.100.200';
    List<String> clipped() => [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      ))
        if (paragraph.getMaxIntrinsicHeight(paragraph.size.width) >
            paragraph.size.height + 0.5)
          paragraph.text.toPlainText(),
    ];
    for (final (size, platform) in const [
      (Size(1440, 900), SupportPlatform.MacOS),
      (Size(1000, 1000), SupportPlatform.MacOS),
      (Size(412, 915), SupportPlatform.Android),
    ]) {
      for (final textScale in const [1.2, 1.4]) {
        await pumpDashboard(
          tester,
          size,
          platform: platform,
          textScale: textScale,
        );
        expect(clipped(), isEmpty, reason: '$size x$textScale');
        expect(tester.takeException(), isNull);
      }
    }

    await teardown(tester);
  });

  testWidgets('larger text grows the rows and narrows the grid', (
    tester,
  ) async {
    await pumpDashboard(tester, const Size(1400, 1100), textScale: 1.2);
    expect(
      rectOf(tester, CurrentOutboundCard).height,
      closeTo(208 * 1.2, 0.01),
    );
    expect(tester.takeException(), isNull);

    await pumpDashboard(tester, const Size(1000, 1100), textScale: 1.2);
    final current = rectOf(tester, CurrentOutboundCard);
    expect(
      current.right,
      lessThan(rectOf(tester, NetworkTakeoverControls).left),
    );
    expect(current.height, closeTo(208 * 1.2, 0.01));
    expect(tester.takeException(), isNull);

    await pumpDashboard(tester, const Size(760, 1000), textScale: 1.2);
    expect(find.byType(ConnectionsTableCard), findsNothing);
    expect(find.byType(OutboundModeBar), findsNothing);
    expect(rectOf(tester, CurrentOutboundCard).width, 560);

    await teardown(tester);
  });

  testWidgets('a narrow desktop window shows the phone cards in a centred '
      'column, takeover in place of the VPN', (tester) async {
    await pumpDashboard(tester, const Size(620, 700));

    final card = rectOf(tester, CurrentOutboundCard);
    expect(card.width, 560);
    expect(card.center.dx, closeTo(310, 0.01));
    expect(find.byType(NetworkTakeoverControls), findsOneWidget);
    expect(find.byType(VpnTile), findsNothing);
    expect(find.byKey(const ValueKey('prism-outbound-modes')), findsOneWidget);
    expect(find.byType(OutboundModeBar), findsNothing);

    await teardown(tester);
  });

  testWidgets('a phone shows the saved cards edge to edge', (tester) async {
    await pumpDashboard(
      tester,
      const Size(400, 900),
      platform: SupportPlatform.Android,
    );

    final card = rectOf(tester, CurrentOutboundCard);
    expect(card.left, 16);
    expect(card.right, 400 - 16);
    expect(find.byType(VpnTile), findsOneWidget);
    expect(find.byType(NetworkTakeoverControls), findsNothing);

    await teardown(tester);
  });

  testWidgets('a tablet or a landscape phone gets the same grid, the VPN '
      'switch in place of the takeover', (tester) async {
    for (final size in const [Size(1280, 800), Size(915, 412)]) {
      await pumpDashboard(tester, size, platform: SupportPlatform.Android);

      final mode = tester.getRect(
        find.byKey(const ValueKey('prism-outbound-modes')),
      );
      final vpn = rectOf(tester, VpnTile);
      expect(vpn.width, closeTo(mode.width, 0.01));
      expect(vpn.top, greaterThan(mode.bottom));
      expect(find.byType(NetworkTakeoverTile), findsNothing);
      expect(find.byType(CurrentOutboundCard), findsOneWidget);
      expect(find.byType(NetworkSpeedCard), findsNothing);
      expect(tester.takeException(), isNull);
    }

    await teardown(tester);
  });
}
