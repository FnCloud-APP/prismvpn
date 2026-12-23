import 'account_style.dart';
import 'benefits.dart';
import 'remote_content.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/brand.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:material_ui/material_ui.dart';
import 'common.dart';
import 'store.dart';
import 'account_widgets.dart';
import 'account_finance.dart';
import 'account_support.dart';
import 'market.dart';

class PrismAccountPage extends StatefulWidget {
  const PrismAccountPage({
    super.key,
    required this.controller,
    required this.busy,
    this.error,
    required this.run,
  });
  final PanelController controller;
  final bool busy;
  final Object? error;
  final Future<void> Function(Future<void> Function()) run;
  @override
  State<PrismAccountPage> createState() => _PrismAccountPageState();
}

class _PrismAccountPageState extends State<PrismAccountPage> {
  bool _hideEmail = false;
  late Future<Json> _info;
  @override
  void initState() {
    super.initState();
    _info = widget.controller.userInfo();
  }

  Future<void> _push(Widget page) async {
    final session = widget.controller.session;
    await panelPush<Object?>(context, page);
    if (mounted && identical(session, widget.controller.session)) {
      setState(() {
        _info = widget.controller.userInfo();
      });
    }
  }

  void _open(String source) => _push(
    FnMarketView(
      baseUrl: source,
      title: context.appLocalizations.v2Official,
      allowUrlParameters: true,
    ),
  );
  Future<void> _gift() async {
    final result = await panelPush<bool>(
      context,
      panelGiftForm(context, widget.controller),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.appLocalizations.v2Submitted)),
      );
      setState(() {
        _info = widget.controller.userInfo();
      });
      await widget.run(widget.controller.refresh);
    }
  }

  Future<void> _logout() async {
    final l = context.appLocalizations;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.v2Logout),
        content: Text(l.v2LogoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.v2Logout),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.run(widget.controller.logout);
    }
  }

  Widget _row(
    String title,
    Glyph glyph,
    Color accent,
    VoidCallback action, {
    String? value,
    bool destructive = false,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    leading: Container(
      width: 34,
      height: 34,
      decoration: ShapeDecoration(
        color: accent.withValues(alpha: .12),
        shape: AppShape.sm,
      ),
      child: GlyphIcon(glyph, color: accent, size: 22),
    ),
    title: Text(
      title,
      style: AppTextStyle.subheadline
          .of(context, emphasized: true)
          .copyWith(color: destructive ? context.colorScheme.error : null),
    ),
    subtitle: value == null
        ? null
        : Text(value, style: AppTextStyle.footnote.of(context)),
    trailing: GlyphIcon(
      AppGlyphs.chevronForward,
      size: 18,
      color: context.colorScheme.onSurfaceVariant,
    ),
    onTap: widget.busy ? null : action,
  );

  Widget _group(String title, Glyph glyph, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 26),
      Padding(
        padding: const EdgeInsets.only(left: 6, bottom: 12),
        child: Row(
          children: [
            GlyphIcon(
              glyph,
              size: 17,
              color: context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      LayoutBuilder(
        builder: (context, room) {
          if (room.maxWidth >= MediaQuery.textScalerOf(context).scale(600)) {
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final row in rows)
                  SizedBox(
                    width: (room.maxWidth - 12) / 2,
                    child: PrismAccountCard(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: row,
                    ),
                  ),
              ],
            );
          }
          return PrismAccountCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.only(left: 72, right: 18),
                      child: Divider(height: 1),
                    ),
                  rows[i],
                ],
              ],
            ),
          );
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final controller = widget.controller;
    final sub = controller.subscription;
    final email = controller.session?.email ?? '';
    final at = email.indexOf('@');
    final masked = at > 2
        ? '${email.substring(0, 2)}***${email.substring(at)}'
        : '***${at >= 0 ? email.substring(at) : ''}';
    final expiry = sub == null
        ? '—'
        : sub.expired
        ? l.v2Expired
        : sub.expiresAt != null && sub.expiresAt! > 0
        ? DateTime.fromMillisecondsSinceEpoch(
            sub.expiresAt! * 1000,
          ).toLocal().toString().split(' ').first
        : l.v2Unlimited;
    final blue = context.colorScheme.primary;
    final purple = context.colorScheme.secondary;
    final ratio = sub != null && sub.total > 0
        ? (sub.used / sub.total).clamp(0.0, 1.0)
        : 0.0;
    return PrismAccountScaffold(
      title: l.v2My,
      primaryAction: IconButtonData(
        glyph: AppGlyphs.refresh,
        tooltip: l.v2Refresh,
        onPressed: widget.busy
            ? null
            : () {
                setState(() {
                  _info = controller.userInfo();
                });
                widget.run(controller.refresh);
              },
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: LayoutBuilder(
            builder: (context, room) {
              final wide = room.maxWidth >= 880;
              final planDetails = <Widget>[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text(
                      sub?.planName.isNotEmpty == true
                          ? sub!.planName
                          : l.v2NoPlan,
                      style: AppTextStyle.headline
                          .of(context)
                          .copyWith(color: blue),
                    ),
                    Text(
                      '${l.v2Expiry}: $expiry',
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(
                            color: sub?.expired == true
                                ? context.colorScheme.error
                                : context.colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(l.v2Usage, style: AppTextStyle.footnote.of(context)),
                    Text(
                      sub == null
                          ? '—'
                          : '${(sub.used / 1073741824).toStringAsFixed(2)} / ${(sub.total / 1073741824).toStringAsFixed(2)} GB',
                      style: AppTextStyle.footnote.of(
                        context,
                        emphasized: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  color: sub?.usable == false
                      ? context.colorScheme.error
                      : blue,
                ),
              ];
              final checkin = PanelCheckinCard(
                controller: controller,
                key: ValueKey(controller.session),
              );
              final profile = PrismAccountCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 84,
                      child: CustomPaint(
                        painter: _AccountWaves(blue),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: CircleAvatar(
                            backgroundColor: blue,
                            foregroundColor: context.colorScheme.onPrimary,
                            radius: 23,
                            child: Text(
                              email.isEmpty
                                  ? 'P'
                                  : email.characters.first.toUpperCase(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _hideEmail ? masked : email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.headline.of(context),
                          ),
                        ),
                        IconButton(
                          tooltip: _hideEmail ? l.v2ShowEmail : l.v2HideEmail,
                          onPressed: () =>
                              setState(() => _hideEmail = !_hideEmail),
                          icon: GlyphIcon(
                            _hideEmail ? AppGlyphs.eyeOff : AppGlyphs.eye,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (!wide) ...planDetails,
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: widget.busy
                          ? null
                          : () => _push(PanelStore(controller: controller)),
                      icon: const GlyphIcon(AppGlyphs.refresh, size: 18),
                      label: Text(sub?.hasPlan == true ? l.v2Renew : l.v2Plans),
                    ),
                  ],
                ),
              );
              final services = <Widget>[
                FutureBuilder<Json>(
                  future: _info,
                  builder: (context, snapshot) =>
                      _group(l.account, AppGlyphs.account, [
                        _row(
                          l.v2Balance,
                          AppGlyphs.resources,
                          blue,
                          () => _push(PanelWalletPage(controller: controller)),
                          value: snapshot.data?['balance'] == null
                              ? '—'
                              : panelMoney(numberOf(snapshot.data!['balance'])),
                        ),
                        _row(
                          l.v2Invite,
                          AppGlyphs.account,
                          blue,
                          () => _push(PanelInvitePage(controller: controller)),
                        ),
                        _row(
                          '福利与套餐管理',
                          AppGlyphs.account,
                          blue,
                          () =>
                              _push(PanelBenefitsPage(controller: controller)),
                        ),
                        _row(
                          l.v2Orders,
                          AppGlyphs.profiles,
                          blue,
                          () => _push(PanelOrders(controller: controller)),
                        ),
                        if (controller.config?.uiEnabled('go_traffic') ?? true)
                          _row(
                            l.trafficUsage,
                            AppGlyphs.connections,
                            blue,
                            () =>
                                _push(PanelTrafficPage(controller: controller)),
                          ),
                        if (controller.config?.uiEnabled('go_gift_card') ??
                            true)
                          _row(l.v2Gift, AppGlyphs.resources, blue, _gift),
                        _row(
                          l.v2Sync,
                          AppGlyphs.sync,
                          blue,
                          () => widget.run(controller.sync),
                        ),
                      ]),
                ),
                _group(l.v2Support, AppGlyphs.info, [
                  _row(
                    l.v2Docs,
                    AppGlyphs.profiles,
                    blue,
                    () => _push(PanelDocumentsPage(controller: controller)),
                  ),
                  _row(
                    l.v2Tickets,
                    AppGlyphs.compose,
                    purple,
                    () => _push(PanelTicketsPage(controller: controller)),
                  ),
                  if (controller.config?.uiEnabled('go_crisp') ?? true)
                    _row(
                      l.v2Contact,
                      AppGlyphs.account,
                      blue,
                      () => _push(PanelSupportPage(controller: controller)),
                    ),
                ]),
                _group(l.v2Official, AppGlyphs.verified, [
                  if (controller.config?.update['more_conf'] is Map)
                    _row(
                      l.v2Ecosystem,
                      AppGlyphs.resources,
                      blue,
                      () => _push(PanelEcosystemPage(controller: controller)),
                    ),
                  if (controller.config?.uiEnabled('go_website') ?? true)
                    _row(
                      l.v2Website,
                      AppGlyphs.link,
                      blue,
                      () => _open(
                        controller.config?.link('invite_url') ?? clientWebsite,
                      ),
                    ),
                  if (controller.config?.update['client_url']
                      case final String url when url.isNotEmpty)
                    _row(
                      l.download,
                      AppGlyphs.arrowDown,
                      blue,
                      () => _open(url),
                    ),
                  if (controller.config?.uiEnabled('go_group') ?? true)
                    if (controller.config?.update['group_url']
                        case final String url when url.isNotEmpty)
                      _row(l.v2Group, AppGlyphs.link, blue, () => _open(url)),
                  _row(
                    l.about,
                    AppGlyphs.info,
                    purple,
                    () => showAboutDialog(
                      context: context,
                      applicationName: clientName,
                      applicationIcon: Image.asset(
                        'assets/images/icon.png',
                        width: 48,
                        height: 48,
                      ),
                    ),
                  ),
                  _row(
                    l.tools,
                    AppGlyphs.tools,
                    blue,
                    () => _push(const ToolsView()),
                  ),
                ]),
                _group(l.v2Manage, AppGlyphs.lock, [
                  _row(
                    l.v2ChangePassword,
                    AppGlyphs.lock,
                    blue,
                    () => _push(panelPasswordForm(context, controller)),
                  ),
                  _row(
                    l.v2Logout,
                    AppGlyphs.arrowBack,
                    const Color(0xFFEF4444),
                    _logout,
                    destructive: true,
                  ),
                ]),
                const SizedBox(height: 16),
                if (widget.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      panelError(context, widget.error!),
                      style: TextStyle(color: context.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 28),
                Center(
                  child: Image.asset(
                    'assets/images/icon.png',
                    width: 48,
                    height: 48,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  clientName,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.headline.of(context),
                ),
                const SizedBox(height: 10),
                Text(
                  l.v2SecureTagline,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ];

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  18,
                  context.sectionsTopPadding,
                  18,
                  24 + context.bottomInset,
                ),
                children: wide
                    ? [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 22,
                          children: [
                            SizedBox(
                              width: 340,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [profile],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PrismAccountCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: planDetails,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  checkin,
                                  ...services,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ]
                    : [
                        profile,
                        const SizedBox(height: 14),
                        checkin,
                        ...services,
                      ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AccountWaves extends CustomPainter {
  const _AccountWaves(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
    );
    canvas.drawColor(color.withValues(alpha: .055), BlendMode.srcOver);
    final paint = Paint()
      ..color = color.withValues(alpha: .27)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7;
    for (int i = 0; i < 44; i++) {
      final y = i * 1.35;
      canvas.drawPath(
        Path()
          ..moveTo(0, 34 + y)
          ..cubicTo(.33 * w, 80 - y, .43 * w, -62 + 2 * y, .72 * w, 44 + y)
          ..quadraticBezierTo(.86 * w, 85 - y, w, 32 + y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_AccountWaves old) => color != old.color;
}
