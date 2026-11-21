import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/account_api.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:fl_clash/services/v2board/document.dart';
import 'package:material_ui/material_ui.dart';
import 'account_widgets.dart';
import 'account_style.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'market.dart';

class PanelTicketsPage extends StatelessWidget {
  const PanelTicketsPage({super.key, required this.controller});
  final PanelController controller;
  @override
  Widget build(BuildContext context) => PanelDataPage<List<Json>>(
    controller: controller,
    title: context.appLocalizations.v2Tickets,
    load: controller.tickets,
    builder: (context, tickets, reload) {
      final l = context.appLocalizations;
      return PanelContent(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: PanelActionButton(
              label: l.v2NewTicket,
              action: () async {
                final levels = [
                  l.v2PriorityLow,
                  l.v2PriorityMedium,
                  l.v2PriorityHigh,
                ];
                final result = await panelPush<bool>(
                  context,
                  PanelFormPage(
                    controller: controller,
                    title: l.v2NewTicket,
                    glyph: AppGlyphs.compose,
                    fields: [
                      PanelField(l.v2Subject),
                      PanelField(l.v2Priority, options: levels),
                      PanelField(l.v2Message, multiline: true),
                    ],
                    submit: (values) async {
                      await controller.createTicket(
                        values[0].trim(),
                        values[2].trim(),
                        levels.indexOf(values[1]),
                      );
                      return true;
                    },
                  ),
                );
                if (result == true && context.mounted) reload();
              },
            ),
          ),
          const SizedBox(height: 20),
          if (tickets.isEmpty) Text(l.v2Empty),
          for (final ticket in tickets) ...[
            PrismAccountCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: ListTile(
                leading: const PrismAccountIcon(AppGlyphs.compose),
                title: Text('${ticket['subject'] ?? ''}'),
                trailing: const GlyphIcon(AppGlyphs.chevronForward, size: 18),
                subtitle: Text(
                  '${numberOf(ticket['status']) == 1 ? l.v2TicketClosed : l.v2TicketOpen} · ${panelDate(ticket['updated_at'] ?? ticket['created_at'])}',
                ),
                onTap: () async {
                  await panelPush<void>(
                    context,
                    PanelTicketPage(
                      controller: controller,
                      id: numberOf(ticket['id']),
                    ),
                  );
                  if (context.mounted) reload();
                },
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      );
    },
  );
}

class PanelTicketPage extends StatelessWidget {
  const PanelTicketPage({
    super.key,
    required this.controller,
    required this.id,
  });
  final PanelController controller;
  final int id;
  @override
  Widget build(BuildContext context) => PanelDataPage<Json>(
    controller: controller,
    title: context.appLocalizations.v2Tickets,
    load: () => controller.ticket(id),
    builder: (context, ticket, reload) {
      final l = context.appLocalizations;
      final messages = panelRows(ticket['message'] ?? []);
      return PanelContent(
        children: [
          Text(
            '${ticket['subject'] ?? ''}',
            style: AppTextStyle.title2.of(context, emphasized: true),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PrismAccountStatus(
              numberOf(ticket['status']) == 1
                  ? l.v2TicketClosed
                  : l.v2TicketOpen,
              pending: numberOf(ticket['status']) == 0,
            ),
          ),
          const SizedBox(height: 24),
          for (final message in messages) ...[
            _PrismTicketMessage(message: message),
            const SizedBox(height: 12),
          ],
          if (numberOf(ticket['status']) == 0) ...[
            PanelActionButton(
              label: l.v2Reply,
              action: () async {
                final result = await panelPush<bool>(
                  context,
                  PanelFormPage(
                    controller: controller,
                    title: l.v2Reply,
                    glyph: AppGlyphs.compose,
                    fields: [PanelField(l.v2Message, multiline: true)],
                    submit: (values) async {
                      await controller.replyTicket(id, values[0].trim());
                      return true;
                    },
                  ),
                );
                if (result == true && context.mounted) reload();
              },
            ),
            const SizedBox(height: 12),
            PanelActionButton(
              label: l.v2CloseTicket,
              destructive: true,
              action: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l.v2CloseTicket),
                    content: Text(l.v2CloseTicketHint),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l.cancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l.confirm),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                await controller.closeTicket(id);
                if (context.mounted) reload();
              },
            ),
          ],
        ],
      );
    },
  );
}

class PanelDocumentsPage extends StatefulWidget {
  const PanelDocumentsPage({super.key, required this.controller});
  final PanelController controller;
  @override
  State<PanelDocumentsPage> createState() => _PanelDocumentsPageState();
}

class _PanelDocumentsPageState extends State<PanelDocumentsPage> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final language = locale.languageCode == 'zh'
        ? 'zh-CN'
        : locale.languageCode == 'en'
        ? 'en-US'
        : locale.toLanguageTag();
    return PanelDataPage<List<Json>>(
      key: ValueKey(language),
      controller: widget.controller,
      title: context.appLocalizations.v2Docs,
      load: () => widget.controller.documents(language),
      builder: (context, docs, reload) {
        final filtered = docs
            .where(
              (doc) => '${doc['title']} ${doc['category']}'
                  .toLowerCase()
                  .contains(_search.toLowerCase()),
            )
            .toList();
        return PanelContent(
          children: [
            TextFormField(
              initialValue: _search,
              decoration: InputDecoration(
                labelText: context.appLocalizations.search,
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(14),
                  child: GlyphIcon(AppGlyphs.search, size: 20),
                ),
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
            const SizedBox(height: 20),
            if (filtered.isEmpty) Text(context.appLocalizations.v2Empty),
            for (final category
                in filtered
                    .map((doc) => '${doc['category'] ?? ''}')
                    .toSet()) ...[
              if (category.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    category,
                    style: AppTextStyle.headline.of(context),
                  ),
                ),
              for (final doc in filtered.where(
                (doc) => '${doc['category'] ?? ''}' == category,
              )) ...[
                PrismAccountCard(
                  spectral: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: ListTile(
                    leading: const PrismAccountIcon(AppGlyphs.profiles),
                    trailing: const GlyphIcon(
                      AppGlyphs.chevronForward,
                      size: 18,
                    ),
                    title: Text('${doc['title'] ?? ''}'),
                    subtitle: Text(panelDate(doc['updated_at'])),
                    onTap: () => panelPush<void>(
                      context,
                      PanelDocumentPage(
                        controller: widget.controller,
                        id: numberOf(doc['id']),
                        language: language,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ],
        );
      },
    );
  }
}

class PanelDocumentPage extends StatelessWidget {
  const PanelDocumentPage({
    super.key,
    required this.controller,
    required this.id,
    required this.language,
  });
  final PanelController controller;
  final int id;
  final String language;
  @override
  Widget build(BuildContext context) => PanelDataPage<Json>(
    controller: controller,
    title: context.appLocalizations.v2Docs,
    load: () => controller.document(id, language),
    builder: (context, document, reload) {
      final html = panelDocumentHtml(document);
      return PanelContent(
        children: [
          Text(
            '${document['title'] ?? ''}',
            style: AppTextStyle.title1.of(context, emphasized: true),
          ),
          const SizedBox(height: 8),
          Text(
            '${document['category'] ?? ''} · ${panelDate(document['updated_at'])}',
            style: AppTextStyle.footnote.of(context),
          ),
          const SizedBox(height: 24),
          PrismAccountCard(
            padding: const EdgeInsets.all(28),
            child: SelectionArea(
              child: HtmlWidget(
                html,
                baseUrl: Uri.tryParse(controller.session?.domain ?? ''),
                textStyle: AppTextStyle.body.of(context).copyWith(height: 1.9),
                onTapUrl: (source) async {
                  final uri = Uri.tryParse(source);
                  if (uri == null ||
                      uri.scheme != 'https' ||
                      uri.host.isEmpty ||
                      uri.userInfo.isNotEmpty) {
                    return false;
                  }
                  await panelPush<void>(
                    context,
                    FnMarketView(
                      baseUrl: source,
                      title: '${document['title'] ?? ''}',
                      allowUrlParameters: true,
                    ),
                  );
                  return true;
                },
              ),
            ),
          ),
        ],
      );
    },
  );
}

class PanelTrafficPage extends StatelessWidget {
  const PanelTrafficPage({super.key, required this.controller});
  final PanelController controller;
  @override
  Widget build(BuildContext context) => PanelDataPage<List<Json>>(
    controller: controller,
    title: context.appLocalizations.trafficUsage,
    load: controller.trafficLog,
    builder: (context, rows, reload) => PanelContent(
      children: [
        if (rows.isNotEmpty) ...[
          PrismAccountMetrics(
            values: [
              (
                label: context.appLocalizations.upload,
                value: panelTraffic(
                  rows.fold<int>(0, (total, row) => total + numberOf(row['u'])),
                ),
                glyph: AppGlyphs.arrowUp,
              ),
              (
                label: context.appLocalizations.download,
                value: panelTraffic(
                  rows.fold<int>(0, (total, row) => total + numberOf(row['d'])),
                ),
                glyph: AppGlyphs.arrowDown,
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        if (rows.isEmpty) Text(context.appLocalizations.v2Empty),
        for (final row in rows) ...[
          PrismAccountCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: ListTile(
              title: Text(panelDate(row['record_at'])),
              subtitle: Text(
                '↑ ${panelTraffic(row['u'])}    ↓ ${panelTraffic(row['d'])}\n${context.appLocalizations.v2TrafficRate}: ${row['server_rate'] ?? 1}× · ${context.appLocalizations.total}: ${panelTraffic(numberOf(row['u']) + numberOf(row['d']))}',
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    ),
  );
}

class PanelSupportPage extends StatelessWidget {
  const PanelSupportPage({super.key, required this.controller});
  final PanelController controller;
  @override
  Widget build(BuildContext context) {
    final crisp = '${controller.config?.update['crisp_id'] ?? ''}'.trim();
    if (RegExp(r'^[a-zA-Z0-9-]{10,64}$').hasMatch(crisp)) {
      return FnMarketView(
        baseUrl: Uri.https('go.crisp.chat', '/chat/embed/', {
          'website_id': crisp,
        }).toString(),
        title: context.appLocalizations.v2Contact,
        allowUrlParameters: true,
      );
    }
    return PanelTicketsPage(controller: controller);
  }
}

class _PrismTicketMessage extends StatelessWidget {
  const _PrismTicketMessage({required this.message});
  final Json message;

  @override
  Widget build(BuildContext context) {
    final mine = message['is_me'] == true || message['is_me'] == 1;
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: ShapeDecoration(
            shape: AppShape.xl,
            color: mine ? scheme.primary : scheme.surfaceContainer,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${mine ? context.appLocalizations.v2My : context.appLocalizations.v2Contact} · ${panelDate(message['created_at'])}',
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(
                      color: mine
                          ? scheme.onPrimary.withValues(alpha: .7)
                          : scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                '${message['message'] ?? ''}',
                style: AppTextStyle.body
                    .of(context)
                    .copyWith(
                      color: mine ? scheme.onPrimary : scheme.onSurface,
                      height: 1.6,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
