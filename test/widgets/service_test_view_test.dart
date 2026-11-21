import 'package:fl_clash/views/service_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../helpers/test_app.dart';

void main() {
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
