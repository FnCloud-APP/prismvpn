import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/views/v2board/account_style.dart';
import 'package:fl_clash/views/v2board/account_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('account surfaces preserve $brightness and selected accent', (
      tester,
    ) async {
      final scheme = ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: brightness,
      );
      ColorScheme? actual;
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          theme: ThemeData(colorScheme: scheme),
          child: PrismAccountScaffold(
            title: 'Account',
            body: Builder(
              builder: (context) {
                actual = Theme.of(context).colorScheme;
                return const PrismAccountCard(child: Text('Content'));
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(actual!.primary, scheme.primary);
      expect(actual!.brightness, brightness);
      expect(tester.takeException(), isNull);
    });
  }
  for (final width in [390.0, 1440.0]) {
    testWidgets('documents and tickets fit $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1000);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _Controller();
      when(() => controller.documents(any())).thenAnswer(
        (_) async => [
          for (var i = 0; i < 6; i++)
            {'id': i, 'title': 'Document $i', 'category': 'Guides'},
        ],
      );
      when(() => controller.tickets()).thenAnswer(
        (_) async => [
          {'id': 1, 'subject': 'Support request', 'status': 0},
        ],
      );
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          child: PanelDocumentsPage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Document 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          child: PanelTicketsPage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Support request'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
