import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/store.dart';
import 'package:fl_clash/views/v2board/nodes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  for (final width in [390.0, 1080.0]) {
    testWidgets('order history adapts and searches locally at $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 920);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _Controller();
      when(() => controller.orders()).thenAnswer(
        (_) async => const [
          PanelOrder('SO-123', 'Basic', 'month_price', 1000, 0),
          PanelOrder('SO-456', 'Plus', 'year_price', 2500, 3),
        ],
      );
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          child: PanelOrders(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(find.text('Basic')).dy;
      expect(
        tester.getTopLeft(find.text('Plus')).dy,
        width >= 760 ? equals(y) : greaterThan(y),
      );
      await tester.enterText(find.byType(EditableText).first, 'so-456');
      await tester.pumpAndSettle();
      expect(find.text('Basic'), findsNothing);
      expect(find.text('Plus'), findsOneWidget);
      verify(() => controller.orders()).called(1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('period switching shows only available plans and prices', (
    tester,
  ) async {
    final controller = _Controller();
    when(() => controller.plans()).thenAnswer(
      (_) async => [
        const PanelPlan(1, 'Basic', 100, {
          'month_price': 1000,
          'year_price': 10000,
        }),
        const PanelPlan(2, 'Annual only', 200, {'year_price': 20000}),
      ],
    );
    await tester.pumpWidget(
      TestApp(
        wrapInProviderScope: true,
        child: PanelStore(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Annual only'), findsNothing);
    await tester.tap(find.byType(ChoiceChip).last);
    await tester.pumpAndSettle();
    expect(find.text('Annual only'), findsOneWidget);
    expect(tester.takeException(), isNull);
    verifyNever(() => controller.createOrder(any(), any(), any()));
  });
  for (final width in [390.0, 1080.0, 1440.0]) {
    testWidgets('store reference layout fits $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1600);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _Controller();
      when(() => controller.plans()).thenAnswer(
        (_) async => [
          for (var i = 0; i < 4; i++)
            PanelPlan(i, 'Plan $i', 100 * (i + 1), {
              'month_price': 1000,
              'year_price': 9000,
            }),
        ],
      );
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          child: PanelStore(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      if (width >= 1080) {
        final y = tester.getTopLeft(find.text('Plan 0')).dy;
        for (var i = 1; i < 3; i++) {
          expect(tester.getTopLeft(find.text('Plan $i')).dy, y);
        }
        expect(tester.getTopLeft(find.text('Plan 3')).dy, greaterThan(y));
      }
      await tester.tap(find.byType(ChoiceChip).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('desktop nodes use five aligned columns and expand', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1080, 1600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const TestApp(
        child: Scaffold(body: SingleChildScrollView(child: ShopNodes())),
      ),
    );
    await tester.pumpAndSettle();
    final y = tester.getTopLeft(find.text('USA1')).dy;
    expect(tester.getTopLeft(find.text('Japan2')).dy, y);
    expect(tester.getTopLeft(find.text('Japan3')).dy, greaterThan(y));
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Fiji'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
