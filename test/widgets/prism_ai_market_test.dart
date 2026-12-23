import 'package:fl_clash/views/v2board/ai.dart';
import 'package:fl_clash/views/v2board/market.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('AI clearly shows that the service is not connected', (
    tester,
  ) async {
    await tester.pumpWidget(
      const TestApp(wrapInProviderScope: true, child: PrismAiView()),
    );
    await tester.pumpAndSettle();
    expect(find.text('AI service is not configured yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('unconfigured marketplace shows setup guidance', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        wrapInProviderScope: true,
        child: FnMarketView(baseUrl: ''),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('shop_url'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
