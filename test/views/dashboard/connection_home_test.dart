import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _Core extends Mock implements CoreController {}

class _Setup extends SetupAction {
  final starts = <bool>[];

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    starts.add(running);
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }
}

void main() {
  for (final success in [true, false]) {
    test(
      'desktop requires a bound listener and OS confirmation ($success)',
      () async {
        final core = _Core();
        final container = ProviderContainer(
          overrides: [
            safeModeProvider.overrideWithValue(false),
            coreHandlerProvider.overrideWithValue(core),
            coreStatusProvider.overrideWithBuild(
              (_, _) => CoreStatus.connected,
            ),
            proxyResultProvider.overrideWith(
              (ref) =>
                  (target: ref.watch(proxyStateProvider), success: success),
            ),
          ],
        );
        addTearDown(container.dispose);
        globalState.container = container;
        final watch = container.listen(connectionPhaseProvider, (_, _) {});
        container.read(runTimeProvider.notifier).value = 1;
        final options = await container.read(vpnOptionsProvider.future);
        when(
          core.listenerStatus,
        ).thenAnswer((_) async => (port: options.port, tun: false));
        expect(watch.read(), ConnectionPhase.starting);
        expect(container.read(listenerProxyProvider).isStart, isFalse);
        container.read(runningVpnOptionsProvider.notifier).value = options;
        await container.read(desktopListenerProvider.future);
        expect(container.read(listenerProxyProvider).isStart, isTrue);
        expect(
          watch.read(),
          success ? ConnectionPhase.systemProxy : ConnectionPhase.proxyFailed,
        );
        // AsyncValue retains the previous port while the new read resolves.
        // A detached core must stop being a proxy target immediately.
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.disconnected;
        expect(watch.read(), ConnectionPhase.coreUnavailable);
        expect(container.read(listenerProxyProvider).isStart, isFalse);
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.connected;
        await container.read(desktopListenerProvider.future);
        expect(container.read(listenerProxyProvider).isStart, isTrue);
        container
            .read(networkSettingProvider.notifier)
            .update((s) => s.copyWith(systemProxy: false));
        expect(watch.read(), ConnectionPhase.local);
        container.read(runTimeProvider.notifier).value = null;
        expect(watch.read(), ConnectionPhase.off);
        expect(container.read(listenerProxyProvider).isStart, isFalse);
      },
    );
  }

  for (final (size, platform) in const [
    (Size(1050, 725), SupportPlatform.MacOS),
    (Size(366, 653), SupportPlatform.MacOS),
    (Size(390, 844), SupportPlatform.Android),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'connection and advanced share a theme at $size $brightness',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final profile = Profile.normal();
          final container = ProviderContainer(
            overrides: [
              profilesProvider.overrideWith(() => TestProfiles([profile])),
              currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
              safeModeProvider.overrideWithValue(true),
            ],
          );
          addTearDown(container.dispose);
          globalState.container = container;
          container.read(viewSizeProvider.notifier).value = size;
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: TestApp(
                theme: ThemeData(brightness: brightness),
                child: DashboardView(platform: platform),
              ),
            ),
          );
          await tester.pump();
          final l = currentAppLocalizations;
          final map = find.byKey(const ValueKey('prism-connection-map'));
          final panel = find.byKey(const ValueKey('prism-connection-panel'));
          final mapElement = tester.element(map);
          final panelElement = tester.element(panel);
          for (final label in [
            l.advancedConfig,
            l.connection,
            l.advancedConfig,
          ]) {
            final toggle = find.byTooltip(label);
            expect(toggle, findsOneWidget);
            expect(Theme.of(tester.element(toggle)).brightness, brightness);
            expect(find.byType(Scaffold), findsOneWidget);
            expect(
              container.read(connectionPhaseProvider),
              ConnectionPhase.preview,
            );
            expect(tester.takeException(), isNull);
            expect(tester.element(map), same(mapElement));
            expect(tester.element(panel), same(panelElement));
            expect(find.text(l.prismPreviewOnly), findsOneWidget);
            final expanded = label == l.connection;
            expect(
              find.text(platform == SupportPlatform.MacOS ? l.tun : 'VPN'),
              expanded ? findsOneWidget : findsNothing,
            );
            for (final mode in Mode.values) {
              expect(find.text(mode.label), findsOneWidget);
            }
            await tester.tap(toggle);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 5));
        },
      );
    }
  }

  for (final platform in [SupportPlatform.Android, SupportPlatform.MacOS]) {
    testWidgets(
      'expanded controls drive the live settings and start action on $platform',
      (tester) async {
        const size = Size(366, 675);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final profile = Profile.normal();
        final setup = _Setup();
        final container = ProviderContainer(
          overrides: [
            profilesProvider.overrideWith(() => TestProfiles([profile])),
            currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
            safeModeProvider.overrideWithValue(false),
            setupActionProvider.overrideWith(() => setup),
          ],
        );
        addTearDown(container.dispose);
        globalState.container = container;
        container.read(viewSizeProvider.notifier).value = size;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: TestApp(child: DashboardView(platform: platform)),
          ),
        );
        await tester.pump();
        final l = currentAppLocalizations;
        await tester.tap(find.byTooltip(l.advancedConfig));
        await tester.pump();
        for (final mode in [Mode.global, Mode.direct, Mode.rule]) {
          await tester.tap(find.text(mode.label));
          await tester.pump();
          expect(container.read(patchClashConfigProvider).mode, mode);
        }
        if (platform == SupportPlatform.MacOS) {
          final tun = container.read(patchClashConfigProvider).tun.enable;
          final proxy = container.read(networkSettingProvider).systemProxy;
          await tester.tap(find.text(l.tun));
          await tester.pump();
          expect(container.read(patchClashConfigProvider).tun.enable, !tun);
          await tester.tap(find.text(l.systemProxy));
          await tester.pump();
          expect(container.read(networkSettingProvider).systemProxy, !proxy);
        } else {
          final vpn = container.read(vpnSettingProvider).enable;
          await tester.tap(find.text('VPN'));
          await tester.pump();
          expect(container.read(vpnSettingProvider).enable, !vpn);
        }
        expect(setup.starts, isEmpty);
        await tester.ensureVisible(find.text(l.v2Connect));
        await tester.tap(find.text(l.v2Connect));
        await tester.pump();
        expect(setup.starts, [true]);
        await tester.tap(find.byTooltip(l.connection));
        await tester.pump();
        expect(setup.starts, [true]);
        await tester.tap(find.text(l.v2Disconnect));
        await tester.pump();
        expect(setup.starts, [true, false]);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 5));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final safe in [true, false]) {
    testWidgets(
      'running time alone cannot turn the dashboard green (safe=$safe)',
      (tester) async {
        final core = _Core();
        when(() => core.watchRoute(false)).thenAnswer((_) async => null);
        final profile = Profile.normal();
        final container = ProviderContainer(
          overrides: [
            coreHandlerProvider.overrideWithValue(core),
            routeTrackerProvider.overrideWithBuild(
              (_, _) => const RouteState(),
            ),
            profilesProvider.overrideWith(() => TestProfiles([profile])),
            currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
            safeModeProvider.overrideWithValue(safe),
            coreStatusProvider.overrideWithBuild(
              (_, _) => CoreStatus.connected,
            ),
          ],
        );
        globalState.container = container;
        addTearDown(container.dispose);
        container.read(runTimeProvider.notifier).value = 1;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const TestApp(
              child: DashboardView(platform: SupportPlatform.MacOS),
            ),
          ),
        );
        await tester.pump();
        expect(container.read(runningVpnOptionsProvider), isNull);
        expect(
          find.textContaining(currentAppLocalizations.connected),
          findsNothing,
        );
        expect(container.read(listenerProxyProvider).isStart, isFalse);
        expect(
          container.read(connectionPhaseProvider),
          safe ? ConnectionPhase.preview : ConnectionPhase.starting,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 5));
      },
    );
  }
}
