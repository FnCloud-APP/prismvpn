import 'package:fl_clash/views/v2board/nodes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets(
    'display nodes expand, animate and dispose without a subscription',
    (tester) async {
      await tester.pumpWidget(
        const TestApp(
          child: Scaffold(body: SingleChildScrollView(child: ShopNodes())),
        ),
      );
      await tester.pumpAndSettle();
      final readings = find.textContaining(
        RegExp(r'^\d+ms$'),
        findRichText: true,
      );
      expect(readings, findsNWidgets(30));
      expect(find.textContaining('Display data'), findsOneWidget);
      final before = tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data)
          .toList();
      await tester.pump(const Duration(seconds: 6));
      final after = tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data)
          .toList();
      expect(after, isNot(equals(before)));
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(readings, findsNWidgets(106));
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(readings, findsNWidgets(30));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 7));
      expect(tester.takeException(), isNull);
    },
  );
}
