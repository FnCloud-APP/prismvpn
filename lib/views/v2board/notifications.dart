import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/services/v2board/notices.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';
import 'client.dart';
import 'common.dart';

String _text(String input) => input
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .trim();

class PanelNotifications extends StatefulWidget {
  const PanelNotifications({
    super.key,
    required this.notices,
    required this.controller,
  });
  final PanelNotices notices;
  final PanelController controller;
  @override
  State<PanelNotifications> createState() => _PanelNotificationsState();
}

class _PanelNotificationsState extends State<PanelNotifications> {
  bool _unreadOnly = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.session != null) {
        widget.notices.refresh();
      }
    });
  }

  Future<void> _mark(Iterable<PanelNotice> items) async {
    try {
      await widget.notices.markRead(items);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(panelError(context, error))));
      }
    }
  }

  Future<void> _open(PanelNotice notice) async {
    await _mark([notice]);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CommonScaffold(
          title: _text(notice.title),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: SelectableText(_text(notice.content)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.notices, widget.controller]),
    builder: (context, _) {
      final strings = context.appLocalizations;
      final notices = widget.notices;
      final rows = notices.items
          .where((item) => !_unreadOnly || !notices.isRead(item))
          .toList();
      return CommonScaffold(
        title: strings.v2Notifications,
        primaryAction: IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: strings.v2Refresh,
          onPressed: widget.controller.session == null || notices.loading
              ? null
              : notices.refresh,
        ),
        iconActions: [
          IconButtonData(
            glyph: AppGlyphs.checkDouble,
            tooltip: strings.v2MarkAllRead,
            onPressed: notices.unread == 0 ? null : () => _mark(notices.items),
          ),
        ],
        body: widget.controller.session == null
            ? Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const PanelAccountView()),
                  ),
                  child: Text(strings.v2Login),
                ),
              )
            : notices.loading && notices.items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : notices.error != null && notices.items.isEmpty
            ? PanelErrorView(error: notices.error!, retry: notices.refresh)
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  context.sectionsTopPadding,
                  16,
                  20 + context.bottomInset,
                ),
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: Text(strings.v2UnreadOnly),
                        selected: _unreadOnly,
                        onSelected: (value) =>
                            setState(() => _unreadOnly = value),
                      ),
                      TextButton(
                        onPressed: notices.unread == 0
                            ? null
                            : () => _mark(notices.items),
                        child: Text(strings.v2MarkAllRead),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (notices.error != null)
                    Text(panelError(context, notices.error!)),
                  if (rows.isEmpty) Center(child: Text(strings.v2Empty)),
                  for (final notice in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CommonCard(
                        child: ListTile(
                          leading: Badge(
                            isLabelVisible: !notices.isRead(notice),
                            child: const GlyphIcon(AppGlyphs.notification),
                          ),
                          title: Text(
                            _text(notice.title),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            _text(notice.content),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: notice.createdAt > 0
                              ? Text(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    notice.createdAt * 1000,
                                  ).toLocal().toString().split(' ').first,
                                )
                              : null,
                          onTap: () => _open(notice),
                        ),
                      ),
                    ),
                ],
              ),
      );
    },
  );
}
