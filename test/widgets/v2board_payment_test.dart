import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/payment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  testWidgets('coupon lives in order information and creating does not pay', (
    tester,
  ) async {
    final controller = _Controller();
    when(
      () => controller.createOrder(1, 'month_price', 'SAVE'),
    ).thenAnswer((_) async => 'new-order');
    when(() => controller.order('new-order')).thenAnswer(
      (_) async =>
          const PanelOrder('new-order', 'Basic', 'month_price', 800, 0),
    );
    when(() => controller.paymentMethods()).thenAnswer((_) async => []);
    await tester.pumpWidget(
      TestApp(
          wrapInProviderScope: true,
        child: PanelPaymentPage(
          controller: controller,
          plan: const PanelPlan(1, 'Basic', 100, {'month_price': 1000}),
          period: 'month_price',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    verifyNever(() => controller.createOrder(any(), any(), any()));
    await tester.enterText(find.byType(TextField), 'SAVE');
    await tester.tap(find.widgetWithText(FilledButton, 'Create order'));
    await tester.pumpAndSettle();
    expect(find.text('new-order'), findsOneWidget);
    expect(find.text('¥8.00'), findsOneWidget);
    verify(() => controller.createOrder(1, 'month_price', 'SAVE')).called(1);
    verifyNever(() => controller.checkout(any(), any()));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
