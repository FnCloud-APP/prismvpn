import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  for (final width in [390.0, 1200.0]) {
    testWidgets('my page fits $width and masks email', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 2400);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _Controller();
      when(() => controller.session).thenReturn(
        const PanelSession('test@example.com', 'token', 'https://panel.test'),
      );
      when(
        () => controller.userInfo(),
      ).thenAnswer((_) async => {'balance': 1234});
      when(() => controller.subscription).thenReturn(
        const PanelSubscription(
          url: '',
          planName: 'Basic',
          planId: 1,
          total: 1073741824,
          used: 536870912,
        ),
      );
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          child: PrismAccountPage(
            controller: controller,
            busy: false,
            run: (action) => action(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Account balance'), findsOneWidget);
      expect(find.text('¥12.34'), findsOneWidget);
      expect(find.text('Help & support'), findsOneWidget);
      await tester.tap(find.byTooltip('Hide email'));
      await tester.pumpAndSettle();
      expect(find.text('te***@example.com'), findsOneWidget);
      expect(find.text('test@example.com'), findsNothing);
      expect(tester.takeException(), isNull);
      if (width == 1200) {
        expect(tester.getSize(find.byType(ListView)).width, 1140);
        expect(
          tester.getTopLeft(find.text('Account balance')).dx,
          greaterThan(tester.getTopRight(find.text('te***@example.com')).dx),
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
