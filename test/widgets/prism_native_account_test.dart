import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/views/v2board/account_finance.dart';
import 'package:fl_clash/views/v2board/account_support.dart';
import 'package:fl_clash/views/v2board/account_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_app.dart';

class _Controller extends Mock implements PanelController {}

void main() {
  late _Controller controller;
  setUp(() {
    controller = _Controller();
    when(() => controller.session).thenReturn(
      const PanelSession('test@example.com', 'test', 'https://panel.test'),
    );
  });
  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(TestApp(wrapInProviderScope: true, child: page));
    await tester.pumpAndSettle();
  }

  testWidgets('documents search categories and open native rich content', (
    tester,
  ) async {
    when(() => controller.documents(any())).thenAnswer(
      (_) async => [
        {'id': 1, 'category': 'Guide', 'title': 'Connect'},
      ],
    );
    when(() => controller.document(1, any())).thenAnswer(
      (_) async => {
        'title': 'Connect',
        'body': '# Native guide\n\nRead inside PrismVPN.',
        'format': 'markdown',
      },
    );
    await show(tester, PanelDocumentsPage(controller: controller));
    expect(find.text('Guide'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'missing');
    await tester.pumpAndSettle();
    expect(find.text('Connect'), findsNothing);
    await tester.enterText(find.byType(TextFormField), 'Connect');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Connect'));
    await tester.pumpAndSettle();
    expect(find.byType(PanelDocumentPage), findsOneWidget);
    expect(
      find.textContaining('Native guide', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'new ticket submits subject, message and priority then refreshes',
    (tester) async {
      when(() => controller.tickets()).thenAnswer((_) async => []);
      when(
        () => controller.createTicket('Help', 'Question', 0),
      ).thenAnswer((_) async {});
      await show(tester, PanelTicketsPage(controller: controller));
      await tester.tap(find.text('New ticket'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Help');
      await tester.enterText(fields.at(1), 'Question');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      verify(() => controller.createTicket('Help', 'Question', 0)).called(1);
      expect(find.byType(PanelFormPage), findsNothing);
      verify(() => controller.tickets()).called(2);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('closing ticket confirms and shows closed status', (
    tester,
  ) async {
    var closed = false;
    when(() => controller.ticket(1)).thenAnswer(
      (_) async => {
        'id': 1,
        'subject': 'Help',
        'status': closed ? 1 : 0,
        'message': [
          {'is_me': true, 'message': 'Hello'},
        ],
      },
    );
    when(() => controller.closeTicket(1)).thenAnswer((_) async {
      closed = true;
    });
    await show(tester, PanelTicketPage(controller: controller, id: 1));
    await tester.tap(find.text('Close ticket'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    verify(() => controller.closeTicket(1)).called(1);
    verify(() => controller.ticket(1)).called(2);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Reply'), findsNothing);
  });
  testWidgets(
    'gift failure retains code and allows retry without false success',
    (tester) async {
      when(
        () => controller.redeemGift('BAD'),
      ).thenThrow(const PanelFailure('request', message: 'Invalid gift'));
      await show(
        tester,
        Builder(builder: (context) => panelGiftForm(context, controller)),
      );
      await tester.enterText(find.byType(TextFormField), 'BAD');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid gift'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'BAD',
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Confirm'))
            .onPressed,
        isNotNull,
      );
      verify(() => controller.redeemGift('BAD')).called(1);
    },
  );
  testWidgets('password mismatch never reaches API', (tester) async {
    await show(
      tester,
      Builder(builder: (context) => panelPasswordForm(context, controller)),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'old-password');
    await tester.enterText(fields.at(1), 'new-password');
    await tester.enterText(fields.at(2), 'wrong-password');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    verifyNever(() => controller.changePassword(any(), any()));
  });
}
