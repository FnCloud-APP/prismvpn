import 'package:fl_clash/views/v2board/ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('model picker filters and updates the selected model', (
    tester,
  ) async {
    await tester.pumpWidget(
      const TestApp(wrapInProviderScope: true, child: PrismAiView()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('GPT-6 Luna'));
    await tester.pumpAndSettle();
    final search = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText?.contains('Claude, GPT') == true,
    );
    await tester.enterText(search, 'Sonnet');
    await tester.pumpAndSettle();
    expect(find.text('Claude Sonnet 5.5'), findsOneWidget);
    expect(find.text('Claude Haiku 5.5'), findsNothing);
    await tester.tap(find.text('Claude Sonnet 5.5'));
    await tester.pumpAndSettle();
    expect(find.text('Claude Sonnet 5.5'), findsOneWidget);
    expect(find.text('GPT-6 Luna'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  for (final size in [
    const Size(390, 700),
    const Size(1440, 1000),
    const Size(700, 400),
  ]) {
    testWidgets('AI reference layout and draft actions fit $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const TestApp(wrapInProviderScope: true, child: PrismAiView()),
      );
      await tester.pumpAndSettle();
      expect(find.text('GPT-6 Luna'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final suggestion = find.widgetWithText(
        OutlinedButton,
        'Help me write an email',
      );
      await tester.ensureVisible(suggestion);
      await tester.tap(suggestion);
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Help me write an email',
      );
      await tester.tap(find.byTooltip('New chat'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
