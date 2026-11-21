import 'package:fl_clash/services/v2board/config.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/services/v2board/notices.dart';
import 'package:fl_clash/views/v2board/notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

class _Storage implements PanelStorage {
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> write(String key, String? value) async {}
}

void main() {
  testWidgets('unread filter and mark all update the notification list', (
    tester,
  ) async {
    final controller = _Controller();
    when(() => controller.session).thenReturn(
      const PanelSession('a@test.com', 'auth', 'https://panel.test'),
    );
    when(() => controller.notices()).thenAnswer(
      (_) async => [
        const PanelNotice(1, 'First notice', 'Message', 1, 1),
        const PanelNotice(2, 'Second notice', 'Other', 1, 1),
      ],
    );
    final notices = PanelNotices(controller, _Storage());
    addTearDown(notices.dispose);
    notices.sessionChanged();
    await tester.pumpWidget(
      TestApp(
        wrapInProviderScope: true,
        child: PanelNotifications(controller: controller, notices: notices),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('First notice'), findsOneWidget);
    await tester.tap(find.byType(FilterChip));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Mark all as read'));
    await tester.pumpAndSettle();
    expect(notices.unread, 0);
    expect(find.text('First notice'), findsNothing);
  });
}
