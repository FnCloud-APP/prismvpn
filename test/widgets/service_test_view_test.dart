import 'package:fl_clash/views/service_test.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('a running timer in preview still shows the direct test hint', (
    tester,
  ) async {
    final c = ProviderContainer(
      overrides: [safeModeProvider.overrideWithValue(true)],
    );
    addTearDown(c.dispose);
    c.read(runTimeProvider.notifier).value = 1000;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const TestApp(child: ServiceTestView()),
      ),
    );
    await tester.pump();
    expect(find.textContaining('connect for VPN results'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disconnected services remain testable', (tester) async {
    await tester.pumpWidget(
      const TestApp(wrapInProviderScope: true, child: ServiceTestView()),
    );
    await tester.pump();
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Test all'),
    );
    expect(button.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
